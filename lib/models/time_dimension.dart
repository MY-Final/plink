/// Supported default bookkeeping & statistics time dimensions.
enum TimeDimension {
  day('日'),
  week('周'),
  month('月'),
  quarter('季度'),
  year('年');

  const TimeDimension(this.label);

  final String label;
}

/// User profile gender preference.
enum UserGender {
  secret('保密'),
  male('男'),
  female('女');

  const UserGender(this.label);

  final String label;
}

/// Optional app lock authentication method (all disabled by default).
enum AppLockType {
  none('已关闭'),
  pin('数字密码'),
  pattern('手势解锁'),
  biometric('指纹 / 生物识别');

  const AppLockType(this.label);

  final String label;
}
