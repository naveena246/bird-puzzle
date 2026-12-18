import 'package:material_ui/material_ui.dart';

import '../../data/models/wildlife.dart';

/// A bird with a cut-out painting in assets/home. Birds with the same [look]
/// have near-identical outlines, so a shadow round never shows two of them.
typedef Bird = ({String id, L10nText name, String look});

/// Gujarati and Hindi names NEED REVIEW by a native speaker.
const birds = <Bird>[
  (
    id: 'peafowl',
    name: L10nText('Indian Peafowl', 'મોર', 'मोर'),
    look: 'peafowl',
  ),
  (
    id: 'green_pigeon',
    name: L10nText('Green Pigeon', 'હરિયાળ', 'हरियल'),
    look: 'green_pigeon',
  ),
  (
    id: 'parakeet',
    name: L10nText('Rose-ringed Parakeet', 'સૂડો', 'गुलाबी-माला तोता'),
    look: 'parakeet',
  ),
  (
    id: 'spotted_owlet',
    name: L10nText('Spotted Owlet', 'ચીબરી', 'खूसट उल्लू'),
    look: 'spotted_owlet',
  ),
  (
    id: 'barbet',
    name: L10nText('Coppersmith Barbet', 'કંસારો', 'छोटा बसंता'),
    look: 'barbet',
  ),
  (
    id: 'shoveler',
    name: L10nText('Northern Shoveler', 'ગયાનો', 'तिदारी बत्तख'),
    look: 'duck',
  ),
  (
    id: 'gadwall',
    name: L10nText('Gadwall', 'લુહાર બતક', 'मैल बत्तख'),
    look: 'duck',
  ),
  (
    id: 'pitta',
    name: L10nText('Indian Pitta', 'નવરંગ', 'नवरंग'),
    look: 'pitta',
  ),
  (
    id: 'spotted_dove',
    name: L10nText('Spotted Dove', 'તલીયો હોલો', 'चितरोखा फ़ाख्ता'),
    look: 'spotted_dove',
  ),
  (
    id: 'serpent_eagle',
    name: L10nText(
      'Crested Serpent Eagle',
      'ચોટલીયો સાપમાર',
      'कलगीदार सर्प चील',
    ),
    look: 'raptor',
  ),
  (
    id: 'osprey',
    name: L10nText('Osprey', 'માછીમાર', 'मछलीमार'),
    look: 'raptor',
  ),
  (
    id: 'eagle_owl',
    name: L10nText('Indian Eagle-Owl', 'ઘુવડ', 'घुग्घू'),
    look: 'raptor',
  ),
  (
    id: 'sunbird',
    name: L10nText('Purple Sunbird', 'શક્કરખોરો', 'शकरखोरा'),
    look: 'sunbird',
  ),
];

/// Appears only in Track the Footprints and Find My Home.
const extraBirds = <Bird>[
  (
    id: 'kingfisher',
    name: L10nText(
      'White-throated Kingfisher',
      'કલકલિયો',
      'श्वेतकंठ कौड़िल्ला',
    ),
    look: 'kingfisher',
  ),
];

Bird birdById(String id) =>
    [...birds, ...extraBirds].firstWhere((b) => b.id == id);

String birdAsset(String id) => 'assets/home/$id.webp';

/// The bird's painting; [color] turns it into a flat silhouette.
Widget birdPicture(String id, {Color? color}) => Image.asset(
  birdAsset(id),
  fit: BoxFit.contain,
  color: color,
  colorBlendMode: color == null ? null : BlendMode.srcIn,
  filterQuality: FilterQuality.medium,
);
