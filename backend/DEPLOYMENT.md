# Cloud Functions Deployment Guide

## Prerequisites

1. **Firebase CLI** installed globally:
   ```bash
   npm install -g firebase-tools
   ```

2. **Node.js 18+** installed

3. **Firebase project** configured (agromap-b7edb)

## Setup

1. Navigate to thefunctions directory:
   ```bash
   cd backend/functions
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Login to Firebase:
   ```bash
   firebase login
   ```

4. Verify project configuration:
   ```bash
   firebase use agromap-b7edb
   ```

## Build

Compile TypeScript to JavaScript:
```bash
npm run build
```

##  Local Testing

Run functions locally with emulators:
```bash
npm run serve
```

This will start:
- Functions emulator on http://localhost:5001
- Firestore emulator on http://localhost:8080

## Deployment

### Deploy all functions:
```bash
npm run deploy
```

### Deploy specific function:
```bash
firebase deploy --only functions:onOpportunityCreated
firebase deploy --only functions:onOpportunityDeleted
firebase deploy --only functions:onApplicationStatusUpdate
firebase deploy --only functions:onProfilePhotoUpdate
firebase deploy --only functions:cleanupOldCache
```

## View Logs

Monitor function logs in real-time:
```bash
npm run logs
```

Or view logs in Firebase Console:
https://console.firebase.google.com/project/agromap-b7edb/functions/logs

## Functions Overview

| Function | Trigger | Purpose |
|----------|---------|---------|
| `onOpportunityCreated` | onCreate | Auto-update stats when opportunity is created |
| `onOpportunityDeleted` | onDelete | Clean up stats and Storage when opportunity deleted |
| `onApplicationStatusUpdate` | onUpdate | Send push notification when application status changes |
| `onProfilePhotoUpdate` | onUpdate | Delete old profile photo from Storage on update |
| `cleanupOldCache` | Scheduled (daily) | Clean up old completed applications |

## Troubleshooting

### Permission denied errors
Ensure your service account has proper IAM roles:
- Cloud Functions Admin
- Storage Admin
- Pub/Sub Admin (for scheduled functions)

### Module not found
Run `npm install` in backend/functions directory

### Deployment fails
Check Firebase billing plan - Cloud Functions require Blaze (pay-as-you-go) plan

## Cost Optimization

- Functions run on minimal instances by default
- Scheduled function runs once per day
- Storage cleanup reduces costs
- Notification failures don't retry indefinitely

## Monitoring

Monitor function performance:
1. Firebase Console → Functions
2. Check invocation count, error rate, execution time
3. Set up alerts for errors in Console → Alerts
