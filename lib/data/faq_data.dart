import '../models/faq_item.dart';

class FAQData {
  static const List<FAQItem> items = [
    FAQItem(
      question: 'Comment créer un compte ?',
      answer: 'Rendez-vous sur la page de connexion et cliquez sur "Créer un compte". Remplissez vos informations personnelles et validez.',
    ),
    FAQItem(
      question: 'Comment postuler à une offre ?',
      answer: 'Connectez-vous, trouvez l\'offre qui vous intéresse et cliquez sur "Postuler" (ou "S\'inscrire gratuitement" pour une formation). Les emplois et les formations sont gratuits.',
    ),
    FAQItem(
      question: 'Comment acheter ou louer du matériel ?',
      answer: 'Ouvrez l\'annonce de matériel, choisissez "Acheter" ou "Louer", puis payez avec Orange Money, Moov Money ou une carte bancaire. Le prix est fixé par l\'administrateur.',
    ),
    FAQItem(
      question: 'Comment ajouter une offre en favoris ?',
      answer: 'Sur la page de détails d\'une offre, cliquez sur l\'icône de signet pour l\'ajouter à vos favoris.',
    ),
    FAQItem(
      question: 'Comment contacter le support ?',
      answer: 'Utilisez le formulaire dans la section "Aide & FAQ" ou envoyez un email à support@burkindiagro.bf.',
    ),
    FAQItem(
      question: 'L\'application est-elle gratuite ?',
      answer: 'Oui, pour les emplois et les formations. Seul le matériel est payant (achat ou location), au prix fixé par l\'administrateur et payable par Orange Money, Moov Money ou carte bancaire.',
    ),
  ];
}
