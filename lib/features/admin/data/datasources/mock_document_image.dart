import 'dart:convert';
import 'dart:typed_data';

/// Image de démonstration (PNG) : la silhouette d'un document tamponné.
///
/// Sert de contenu aux justificatifs en mode simulé, pour que l'écran de
/// vérification affiche une vraie image sans aucun fichier sur l'appareil.
final Uint8List mockDocumentImage = base64Decode(_data);

const String _data =
    'iVBORw0KGgoAAAANSUhEUgAAAPAAAAFKCAIAAACsEUViAAADwUlEQVR42u3dva3CMBiGUWZg'
    'niiiYjhGQVRMgUTHMBSp6KlQyM/n10c67SXm6pEVW044PF5PiHHwL0DQUD7oaXpDowSNoEHQ'
    'IGgQNIIWNIIGQYOgQdAIWtAIGgQNgoa1gz5eRliVoBG0oBG0oBE0CBpBCxpBCxpBg6BB0Aha'
    '0Aha0AgaBA2CRtCCRtCCRtAgaBA0ghY0ghY0ggZBg6ARtFeB4VVgIGgQNAgaBI2gQdAgaBA0'
    'ghY0ggZBg6BB0Aha0Ah6OJ8oQs2CFrSgBS1oQSNoQSNoQQta0LbtEDQIGgQNgkbQgkbQIGgQ'
    'NAgaQQsaQYOgQdAgaAQNggZBg6BB0AgaBA2CBkHDskFf7zfiCRpBCxpBCxpBWxRiUQiCBkGD'
    'oEHQCBoEDYIGQSNoQSNoEDQIGhwfpdvDq4JG0IJG0NBA0GCXAwQNgkbQgkbQIGgQNAgaQYOg'
    'QdAgaBA0gnZ8FOehQdAgaARtUYhFIQgaBA2CBkEjaBA0CBoEDYJG0CBoEDR4YoVdD3AKGkEL'
    'GkELGkGDXQ4QNAgaBI2gQdAgaBA0CBpBg6BB0CBoBO34KF54LmgEDYIGi0IsCgWNoEHQIGgQ'
    'NIIWNIIGQYOgQdAIGgQNggZPrOD4qKARtKARNHhiBexygKARNAgaBA2CBkEjaBA0CBoEDYJG'
    '0OCJFfo5wCloBC1oBC1oBA12OUDQIGgQNIIGQYOgQdAgaAQNggZBg6ARtOOjeOG5oBE0CBos'
    'CrEoFDSCBkGDoEHQCFrQCBoEDYIGQSNoEDQIGjyxguOjgkbQgkbQ4IkVsMsBgkbQIGgQNAga'
    'BI2gQdAgaBA0CBpBgydW6OcAp6ARtKARtKARNNjlAEGDoNnC8TIKmlbb/Z2gSei4ctmClvK4'
    'FEFTseYN/lbQrJ5yhY8SNAskWPYzBc2e5VVoWtD91tzuJQTNpqnt2LSg1RzVtKDVHHVRQfcV'
    'dPx1BW16jrq0oNUcNQBBu9mIGoOgTc9RwxC06TlqJIIWtKBxv1F1MII2PUeN59+gh/OJL4IW'
    'tKAFLWhBC1rQghY0FoWCxp7dHkMStBnaDI2gBY2gBY2gBY2gBS1oQWPnzmk7nIcWNIIWNJ4p'
    'FLRJuvExCNokHTUAQWs66tKCduMRdV1Bm6SjLipoTUfd5wha01F37YLWdNS+iqC7btqvYKHp'
    'ujULWtN+SZborP3WN4FNz1Ph6wiaBbKu80UEzfyyC45f0PxUeStDFTRRBI2gQdAgaBA0ghY0'
    'ggZBg6BB0Aha0AgaBA2ChhlBQwBBI2io6gPYu7p91h97HQAAAABJRU5ErkJggg==';
