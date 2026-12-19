import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/hooks/use_debounce.dart';
import 'package:app/core/utils/text/normalize_arabic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// A search box's controller, its live text and the settled text.
class DebouncedSearch {
  final TextEditingController controller;
  final ValueNotifier<String> value;

  /// The text as typed, once typing paused [Time.searchDebounce]: show this
  /// ("No results for ‹debounced›").
  final String debounced;

  DebouncedSearch({
    required this.controller,
    required this.value,
    required this.debounced,
  });

  /// What to send and filter with: [debounced], trimmed and with Arabic
  /// spelling normalised ([normalizeArabic]). A new value starts a new
  /// request; the paging controller cancels the one before it.
  String get query => normalizeArabic(debounced).trim();
}

DebouncedSearch useDebouncedSearch({Duration delay = Time.searchDebounce}) {
  final controller = useTextEditingController();
  final value = useState('');
  final debounced = useDebounce(value.value, delay);

  // sync controller -> value
  useEffect(() {
    void listener() => value.value = controller.text;
    controller.addListener(listener);
    return () => controller.removeListener(listener);
  }, [controller]);

  return DebouncedSearch(
    controller: controller,
    value: value,
    debounced: debounced,
  );
}
