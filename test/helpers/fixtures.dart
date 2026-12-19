import 'dart:convert';
import 'dart:io';

/// The JSON in `test/fixtures/<path>`: a server answer saved as it came
/// (from the server, or the example in docs/api).
Object? fixture(String path) =>
    jsonDecode(File('test/fixtures/$path').readAsStringSync());
