import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

admin.initializeApp();

const db = admin.firestore();
const storage = admin.storage();

/**
 * Automatically update stats when a new opportunity is created
 */
export const onOpportunityCreated = functions.firestore
    .document("opportunities/{oppId}")
    .onCreate(async (snapshot: functions.firestore.QueryDocumentSnapshot,
        context: functions.EventContext) => {
        try {
            const data = snapshot.data();
            const type = data.type; // e.g., 'emploi', 'formation'

            const statsRef = db.collection("metadata").doc("stats");

            await db.runTransaction(async (transaction: admin.firestore.Transaction) => {
                const statsDoc = await transaction.get(statsRef);
                const currentCount = statsDoc.data()?.[type] || 0;
                transaction.set(
                    statsRef,
                    { [type]: currentCount + 1 },
                    { merge: true }
                );
            });

            functions.logger.info(
                `Stats updated for type: ${type}, oppId: ${context.params.oppId}`
            );
        } catch (error) {
            functions.logger.error("Error updating stats:", error);
            throw error;
        }
    });

/**
 * Automatically clean up stats when an opportunity is deleted
 */
export const onOpportunityDeleted = functions.firestore
    .document("opportunities/{oppId}")
    .onDelete(async (snapshot: functions.firestore.QueryDocumentSnapshot,
        context: functions.EventContext) => {
        try {
            const data = snapshot.data();
            const type = data.type;
            const oppId = context.params.oppId;

            // Update stats
            const statsRef = db.collection("metadata").doc("stats");
            await db.runTransaction(async (transaction: admin.firestore.Transaction) => {
                const statsDoc = await transaction.get(statsRef);
                const currentCount = statsDoc.data()?.[type] || 0;
                transaction.set(
                    statsRef,
                    { [type]: Math.max(0, currentCount - 1) },
                    { merge: true }
                );
            });

            // Clean up Storage files
            try {
                const bucket = storage.bucket();
                const [files] = await bucket.getFiles({
                    prefix: `opportunities/${oppId}/`,
                });

                const deletePromises = files.map((file: admin.storage.File) => file.delete());
                await Promise.all(deletePromises);

                functions.logger.info(
                    `Deleted ${files.length} files for opportunity ${oppId}`
                );
            } catch (storageError) {
                functions.logger.warn("Error cleaning up storage:", storageError);
                // Don't throw - stats update is more important
            }

            functions.logger.info(`Opportunity deleted: ${oppId}, type: ${type}`);
        } catch (error) {
            functions.logger.error("Error in onOpportunityDeleted:", error);
            throw error;
        }
    });

/**
 * Send a notification when an application status is updated
 */
export const onApplicationStatusUpdate = functions.firestore
    .document("applications/{appId}")
    .onUpdate(async (change: functions.Change<functions.firestore.QueryDocumentSnapshot>,
        context: functions.EventContext) => {
        try {
            const newValue = change.after.data();
            const previousValue = change.before.data();

            if (newValue.status !== previousValue.status) {
                const userId = newValue.userId;
                const status = newValue.status;
                const oppTitle = newValue.opportunityTitle;

                // Fetch user device token (stored in users collection)
                const userDoc = await db.collection("users").doc(userId).get();
                const token = userDoc.data()?.fcmToken;

                if (token) {
                    const message = {
                        notification: {
                            title: "Mise à jour de votre candidature",
                            body: `Votre candidature pour "${oppTitle}" est maintenant ${status}.`,
                        },
                        data: {
                            applicationId: context.params.appId,
                            opportunityId: newValue.opportunityId,
                            status: status,
                        },
                        token: token,
                    };

                    await admin.messaging().send(message);
                    functions.logger.info(
                        `Notification sent to user ${userId} for app ${context.params.appId}`
                    );
                } else {
                    functions.logger.warn(`No FCM token found for user ${userId}`);
                }
            }
        } catch (error) {
            functions.logger.error("Error in onApplicationStatusUpdate:", error);
            // Don't throw - we don't want to retry failed notifications indefinitely
        }
    });

/**
 * Clean up user data when profile photo is updated
 */
export const onProfilePhotoUpdate = functions.firestore
    .document("users/{userId}")
    .onUpdate(async (change: functions.Change<functions.firestore.QueryDocumentSnapshot>,
        context: functions.EventContext) => {
        try {
            const oldData = change.before.data();
            const newData = change.after.data();

            // If avatar URL changed and old one exists, delete old photo
            if (
                oldData.avatarUrl &&
                newData.avatarUrl &&
                oldData.avatarUrl !== newData.avatarUrl
            ) {
                try {
                    const bucket = storage.bucket();
                    const oldPath = oldData.avatarUrl.split("/o/")[1]?.split("?")[0];

                    if (oldPath) {
                        const decodedPath = decodeURIComponent(oldPath);
                        await bucket.file(decodedPath).delete();
                        functions.logger.info(`Deleted old profile photo: ${decodedPath}`);
                    }
                } catch (storageError) {
                    functions.logger.warn("Error deleting old profile photo:", storageError);
                }
            }
        } catch (error) {
            functions.logger.error("Error in onProfilePhotoUpdate:", error);
        }
    });

/**
 * Scheduled function to clean up old cache data (runs daily)
 */
export const cleanupOldCache = functions.pubsub
    .schedule("every 24 hours")
    .onRun(async (context: functions.EventContext) => {
        try {
            const thirtyDaysAgo = new Date();
            thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

            // Clean up old completed applications
            const oldApps = await db
                .collection("applications")
                .where("status", "in", ["approved", "rejected"])
                .where("timestamp", "<", thirtyDaysAgo)
                .get();

            const batch = db.batch();
            let count = 0;

            oldApps.docs.forEach((doc: admin.firestore.QueryDocumentSnapshot) => {
                batch.delete(doc.ref);
                count++;
            });

            if (count > 0) {
                await batch.commit();
                functions.logger.info(`Cleaned up ${count} old applications`);
            }

            return null;
        } catch (error) {
            functions.logger.error("Error in cleanupOldCache:", error);
            throw error;
        }
    });
