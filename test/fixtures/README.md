# Fixtures

Server answers, saved as JSON, that data source tests play through
`FakeHttp` (test/helpers/fake_http.dart) and read with `fixture()`
(test/helpers/fixtures.dart). One folder per feature.

Copy each answer from the real server or from the contract in `docs/api/`;
never write it from the app's own models. `auth/` follows the login answer of
the base's default backend shape (`{"data": ..., "message": ...}`, see
`lib/core/network/api_envelope.dart`); replace it with the app's real answer
when its contract arrives.
