import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../models/course.dart';
import '../../services/api_service.dart';
import '../../l10n/app_localizations.dart';

/// Liste des certificats obtenus par l'utilisateur.
class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key});

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  late Future<List<Certificate>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().getMyCertificates();
  }

  Future<void> _download(Certificate cert) async {
    try {
      final bytes = cert.isFormation
          ? await ApiService().downloadFormationCertificate(cert.formationId ?? cert.courseId)
          : await ApiService().downloadCertificate(cert.id);
      if (kIsWeb) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Téléchargement non disponible sur le web')),
        );
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final safeNumber = cert.certificateNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final file = File('${dir.path}/certificat-$safeNumber.pdf');
      await file.writeAsBytes(bytes, flush: true);
      await OpenFilex.open(file.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Certificat enregistré : ${file.path}'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myCertificates)),
      body: FutureBuilder<List<Certificate>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Impossible de charger les certificats', textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() => _future = ApiService().getMyCertificates()),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              ),
            );
          }
          final certs = snapshot.data ?? [];
          if (certs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Aucun certificat pour le moment.\nTerminez une formation pour obtenir votre certificat.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: certs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final cert = certs[index];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.cream,
                    child: Icon(Icons.verified, color: AppColors.success),
                  ),
                  title: Text(cert.courseTitle ?? 'Formation', style: AppTextStyles.bodyBold),
                  subtitle: Text(
                    'N° ${cert.certificateNumber}\n${cert.issuedAt ?? ''}',
                    style: AppTextStyles.caption,
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.download),
                    tooltip: 'Télécharger / Ouvrir',
                    onPressed: () => _download(cert),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
