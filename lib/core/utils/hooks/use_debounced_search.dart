import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/utils/constants/sizes.dart';
import 'package:app/core/utils/hooks/use_debounce.dart';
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

  /// What to send: [debounced], trimmed, otherwise exactly as typed
  /// ([ApiEnvelope.searchQuery]; a backend that wants Arabic spelling
  /// normalised turns on [ApiEnvelope.normalizeSearchQuery]). A list filtered
  /// on the device matches it with `matchesSearch`, which normalises both
  /// sides. A new value starts a new request; the paging controller cancels
  /// the one before it.
  String get query => ApiEnvelope.searchQuery(debounced);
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
