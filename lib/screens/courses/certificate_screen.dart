import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';
import '../../l10n/app_localizations.dart';

/// Écran de délivrance du certificat : informations + téléchargement PDF.
class CertificateScreen extends StatefulWidget {
  final String certificateId;
  final String courseTitle;
  final String userName;

  const CertificateScreen({
    super.key,
    required this.certificateId,
    required this.courseTitle,
    required this.userName,
  });

  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen> {
  bool _loading = true;
  String? _certificateNumber;
  String? _issuedAt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final certificates = await ApiService().getMyCertificates();
      final cert = certificates.firstWhere(
        (c) => c.id == widget.certificateId,
        orElse: () => certificates.first,
      );
      if (!mounted) return;
      setState(() {
        _certificateNumber = cert.certificateNumber;
        _issuedAt = cert.issuedAt;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _download() async {
    try {
      final bytes = await ApiService().downloadCertificate(widget.certificateId);
      if (kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Le téléchargement n\'est pas disponible sur le web'),
            backgroundColor: AppColors.warning,
          ),
        );
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final safe = (_certificateNumber ?? widget.certificateId)
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final file = File('${dir.path}/certificat-$safe.pdf');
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
        SnackBar(
          content: Text('Erreur lors du téléchargement du certificat: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.congratulations)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.verified,
                    size: 80,
                    color: AppColors.success,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.congratulations,
                    style: AppTextStyles.h2.copyWith(color: AppColors.success),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.courseTitle,
                    style: AppTextStyles.h3,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            l10n.certificateNumber,
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _certificateNumber ?? '-',
                            style: AppTextStyles.bodyBold,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.courseCompleted,
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _issuedAt ?? '-',
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  CustomButton(
                    text: l10n.certificateDownload,
                    onPressed: _download,
                    isFullWidth: true,
                    icon: Icons.download,
                  ),
                ],
              ),
            ),
    );
  }
}
