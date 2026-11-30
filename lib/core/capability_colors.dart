import 'package:material_ui/material_ui.dart';

import '../features/intelligence/models/task_registry.dart';
import '../features/models/catalogue/catalogue_model.dart';
import 'theme.dart';

// Constant capability color palette used consistently across Provider Models,
// TaskTagEditor, Explore Models, and Active Models.
abstract final class KrithaCapabilityColors {
  static Color get textGeneration => KrithaColors.accentText;
  static const Color imageUnderstanding = Color(0xFF8B5CF6);
  static const Color videoUnderstanding = Color(0xFF6366F1);
  static const Color audioUnderstanding = Color(0xFF14B8A6);
  static const Color asr = Color(0xFF0EA5E9);
  static const Color tts = Color(0xFFF59E0B);
  static const Color imageGeneration = Color(0xFFEC4899);
  static const Color videoGeneration = Color(0xFF10B981);
  static const Color embeddings = Color(0xFF64748B);
}

Color capabilityColor(ModelCapability capability) {
  return switch (capability) {
    ModelCapability.text => KrithaCapabilityColors.textGeneration,
    ModelCapability.vision => KrithaCapabilityColors.imageUnderstanding,
    ModelCapability.video => KrithaCapabilityColors.videoUnderstanding,
    ModelCapability.audio => KrithaCapabilityColors.audioUnderstanding,
    ModelCapability.speechRecognition => KrithaCapabilityColors.asr,
    ModelCapability.textToSpeech => KrithaCapabilityColors.tts,
    ModelCapability.imageGeneration => KrithaCapabilityColors.imageGeneration,
    ModelCapability.embeddings => KrithaCapabilityColors.embeddings,
  };
}

Color taskColor(AiTaskId task) {
  return switch (task) {
    AiTaskId.textGeneration => KrithaCapabilityColors.textGeneration,
    AiTaskId.imageTextToText => KrithaCapabilityColors.imageUnderstanding,
    AiTaskId.videoTextToText => KrithaCapabilityColors.videoUnderstanding,
    AiTaskId.audioUnderstanding => KrithaCapabilityColors.audioUnderstanding,
    AiTaskId.automaticSpeechRecognition => KrithaCapabilityColors.asr,
    AiTaskId.textToSpeech || AiTaskId.audioGeneration =>
      KrithaCapabilityColors.tts,
    AiTaskId.textToImage || AiTaskId.imageEditing =>
      KrithaCapabilityColors.imageGeneration,
    AiTaskId.videoGeneration => KrithaCapabilityColors.videoGeneration,
    AiTaskId.embeddings => KrithaCapabilityColors.embeddings,
  };
}

Color taskColorById(String taskId) {
  final parsed = AiTaskId.fromId(taskId);
  if (parsed != null) return taskColor(parsed);
  return switch (taskId) {
    'textGeneration' => KrithaCapabilityColors.textGeneration,
    'imageUnderstanding' => KrithaCapabilityColors.imageUnderstanding,
    'videoUnderstanding' => KrithaCapabilityColors.videoUnderstanding,
    'audioUnderstanding' => KrithaCapabilityColors.audioUnderstanding,
    'asr' => KrithaCapabilityColors.asr,
    'tts' => KrithaCapabilityColors.tts,
    'imageGeneration' => KrithaCapabilityColors.imageGeneration,
    'videoGeneration' => KrithaCapabilityColors.videoGeneration,
    _ => KrithaCapabilityColors.textGeneration,
  };
}
