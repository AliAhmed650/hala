import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hala/data/backup_crypto.dart';
import 'package:hala/data/store.dart';

import 'cycle_engine_test.dart' show MemoryVault;

void main() {
  test('round trip, and plain text is not visible', () async {
    final sealed =
        await BackupCrypto.encrypt('cramps مغص', 'secret123', rounds: 1000);
    expect(sealed, isNot(contains('cramps')));
    expect(await BackupCrypto.decrypt(sealed, 'secret123'), 'cramps مغص');
  });

  test('wrong passphrase fails', () async {
    final sealed = await BackupCrypto.encrypt('x', 'secret123', rounds: 1000);
    await expectLater(BackupCrypto.decrypt(sealed, 'other1234'),
        throwsA(isA<SecretBoxAuthenticationError>()));
  });

  test('bad backup leaves local data untouched', () async {
    final store = Store(MemoryVault())..profile.name = 'A';
    await expectLater(store.restoreFrom('{"profile":{}}'), throwsA(anything));
    expect(store.profile.name, 'A');
  });
}
