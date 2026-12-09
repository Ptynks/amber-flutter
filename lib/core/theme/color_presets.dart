import 'dart:ui';

/// Bảng màu chủ đạo — port 1-1 từ `components/ColorPalette.ts` của bản RN.
class ColorPreset {
  const ColorPreset(this.name, this.light, this.dark);

  final String name;
  final Color light;
  final Color dark;
}

const List<ColorPreset> colorPresets = [
  ColorPreset('Rose', Color(0xFFd6345c), Color(0xFFe84670)),
  ColorPreset('Blue', Color(0xFF3b82f6), Color(0xFF60a5fa)),
  ColorPreset('Emerald', Color(0xFF10b981), Color(0xFF34d399)),
  ColorPreset('Amber', Color(0xFFf59e0b), Color(0xFFfbbf24)),
  ColorPreset('Purple', Color(0xFF8b5cf6), Color(0xFFa78bfa)),
  ColorPreset('Teal', Color(0xFF14b8a6), Color(0xFF2dd4bf)),
  ColorPreset('Indigo', Color(0xFF6366f1), Color(0xFF818cf8)),
  ColorPreset('Orange', Color(0xFFf97316), Color(0xFFfb923c)),
  ColorPreset('Pink', Color(0xFFec4899), Color(0xFFf472b6)),
  ColorPreset('Cyan', Color(0xFF06b6d4), Color(0xFF22d3ee)),
  ColorPreset('Lime', Color(0xFF84cc16), Color(0xFFa3e635)),
  ColorPreset('Red', Color(0xFFef4444), Color(0xFFf87171)),
];

/// Index của preset mặc định — **Amber** (`colorPresets[3]`), khớp tên app.
/// Cài mới nhận màu này; máy đã lưu `color_index` thì giữ nguyên lựa chọn cũ.
const int defaultColorIndex = 3;
