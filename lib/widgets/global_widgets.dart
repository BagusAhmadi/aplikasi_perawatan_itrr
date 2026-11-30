import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ==========================================
// 1. WIDGET LABEL FORM
// ==========================================
class GlobalFormLabel extends StatelessWidget {
  final String text;
  const GlobalFormLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Color(0xFF333333),
        ),
      ),
    );
  }
}

// ==========================================
// 2. WIDGET DROPDOWN FORM
// ==========================================
class GlobalDropdown extends StatelessWidget {
  final String hint;
  final String? value;
  final List<String> items;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  const GlobalDropdown({
    super.key,
    required this.hint,
    required this.value,
    required this.items,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        hint: Text(
          hint,
          style: TextStyle(
            fontSize: 14,
            color: enabled ? Colors.grey[600] : Colors.grey[400],
          ),
        ),
        icon: Icon(
          Icons.keyboard_arrow_down,
          color: enabled ? Colors.grey[800] : Colors.grey[400],
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: enabled ? Colors.white : const Color(0xFFEEEEEE),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF3F51B5), width: 2),
          ),
        ),
        onChanged: enabled ? onChanged : null,
        items: items.map((String item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(
              item,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ==========================================
// 3. WIDGET INPUT ANGKA (GLOBAL)
// ==========================================
class GlobalNumberField extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final Widget? bottomWidget;

  const GlobalNumberField({
    super.key, 
    required this.label,
    this.controller,
    this.onChanged,
    this.bottomWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          onChanged: onChanged, 
          enabled: onChanged != null, 
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,-]')),
          ],
          decoration: InputDecoration(
            hintText: 'Masukkan angka & jika nilainya tidak diketahui cukup diisi "-" saja',
            hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.black26),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF3F51B5), width: 2),
            ),
          ),
        ),
        if (bottomWidget != null) 
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: bottomWidget,
          ),
        const Divider(height: 24, thickness: 1, color: Color(0xFFEEEEEE)),
      ],
    );
  }
}

// ==========================================
// 4. WIDGET RADIO BAIK/RUSAK (GLOBAL)
// ==========================================
class GlobalRadioRow extends StatelessWidget {
  final String label;
  final String groupValue;
  final ValueChanged<String?> onChanged;

  const GlobalRadioRow({
    super.key,
    required this.label,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
        const SizedBox(height: 4),
        Row(
          children: [
            Radio<String>(
              value: 'baik',
              groupValue: groupValue,
              onChanged: onChanged,
              activeColor: const Color(0xFF3F51B5),
            ),
            const Text('Baik', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 16),
            Radio<String>(
              value: 'rusak',
              groupValue: groupValue,
              onChanged: onChanged,
              activeColor: const Color(0xFF3F51B5),
            ),
            const Text('Rusak', style: TextStyle(fontSize: 14)),
          ],
        ),
        const Divider(height: 24, thickness: 1, color: Color(0xFFEEEEEE)),
      ],
    );
  }
}

// ==========================================
// 5. WIDGET TOMBOL UTAMA (GLOBAL)
// ==========================================
class GlobalSubmitButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData icon;

  const GlobalSubmitButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon = Icons.save,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: (onPressed == null || isLoading) ? null : onPressed,
      icon: isLoading
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Icon(icon),
      label: Text(isLoading ? 'Memproses...' : text),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF3F51B5),
        disabledBackgroundColor: const Color(0xFFB0BEC5),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}