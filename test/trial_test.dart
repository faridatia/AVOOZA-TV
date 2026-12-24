import 'package:flutter_test/flutter_test.dart';
import '../lib/trial.dart';

void main(){
  test('only valid server-issued trial states are accepted',(){
    expect(TrialStatus.parse({'status':'active','remaining_seconds':1296000}).active,isTrue);
    expect(TrialStatus.parse({'status':'expired','remaining_seconds':0}).active,isFalse);
    expect(TrialStatus.parse({'status':'not_started','remaining_seconds':0}).active,isFalse);
    for(final value in [
      {'status':'active','remaining_seconds':0},
      {'status':'active','remaining_seconds':1296001},
      {'status':'expired','remaining_seconds':1},
      {'status':'active','remaining_seconds':'15'},
    ]) {
      expect(()=>TrialStatus.parse(value),throwsFormatException);
    }
  });
}
