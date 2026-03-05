// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UsersTableTable extends UsersTable
    with TableInfo<$UsersTableTable, UsersTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsersTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _emailEncryptedMeta =
      const VerificationMeta('emailEncrypted');
  @override
  late final GeneratedColumn<String> emailEncrypted = GeneratedColumn<String>(
      'email_encrypted', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<UserRole, String> role =
      GeneratedColumn<String>('role', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<UserRole>($UsersTableTable.$converterrole);
  static const VerificationMeta _jwtTokenMeta =
      const VerificationMeta('jwtToken');
  @override
  late final GeneratedColumn<String> jwtToken = GeneratedColumn<String>(
      'jwt_token', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _refreshTokenMeta =
      const VerificationMeta('refreshToken');
  @override
  late final GeneratedColumn<String> refreshToken = GeneratedColumn<String>(
      'refresh_token', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _displayNameEncryptedMeta =
      const VerificationMeta('displayNameEncrypted');
  @override
  late final GeneratedColumn<String> displayNameEncrypted =
      GeneratedColumn<String>('display_name_encrypted', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        emailEncrypted,
        role,
        jwtToken,
        refreshToken,
        displayNameEncrypted,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'users';
  @override
  VerificationContext validateIntegrity(Insertable<UsersTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('email_encrypted')) {
      context.handle(
          _emailEncryptedMeta,
          emailEncrypted.isAcceptableOrUnknown(
              data['email_encrypted']!, _emailEncryptedMeta));
    } else if (isInserting) {
      context.missing(_emailEncryptedMeta);
    }
    if (data.containsKey('jwt_token')) {
      context.handle(_jwtTokenMeta,
          jwtToken.isAcceptableOrUnknown(data['jwt_token']!, _jwtTokenMeta));
    }
    if (data.containsKey('refresh_token')) {
      context.handle(
          _refreshTokenMeta,
          refreshToken.isAcceptableOrUnknown(
              data['refresh_token']!, _refreshTokenMeta));
    }
    if (data.containsKey('display_name_encrypted')) {
      context.handle(
          _displayNameEncryptedMeta,
          displayNameEncrypted.isAcceptableOrUnknown(
              data['display_name_encrypted']!, _displayNameEncryptedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UsersTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsersTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      emailEncrypted: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}email_encrypted'])!,
      role: $UsersTableTable.$converterrole.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}role'])!),
      jwtToken: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}jwt_token']),
      refreshToken: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}refresh_token']),
      displayNameEncrypted: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}display_name_encrypted']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $UsersTableTable createAlias(String alias) {
    return $UsersTableTable(attachedDatabase, alias);
  }

  static TypeConverter<UserRole, String> $converterrole =
      const UserRoleConverter();
}

class UsersTableData extends DataClass implements Insertable<UsersTableData> {
  final String id;
  final String emailEncrypted;
  final UserRole role;
  final String? jwtToken;
  final String? refreshToken;
  final String? displayNameEncrypted;
  final DateTime createdAt;
  final DateTime updatedAt;
  const UsersTableData(
      {required this.id,
      required this.emailEncrypted,
      required this.role,
      this.jwtToken,
      this.refreshToken,
      this.displayNameEncrypted,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['email_encrypted'] = Variable<String>(emailEncrypted);
    {
      map['role'] =
          Variable<String>($UsersTableTable.$converterrole.toSql(role));
    }
    if (!nullToAbsent || jwtToken != null) {
      map['jwt_token'] = Variable<String>(jwtToken);
    }
    if (!nullToAbsent || refreshToken != null) {
      map['refresh_token'] = Variable<String>(refreshToken);
    }
    if (!nullToAbsent || displayNameEncrypted != null) {
      map['display_name_encrypted'] = Variable<String>(displayNameEncrypted);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UsersTableCompanion toCompanion(bool nullToAbsent) {
    return UsersTableCompanion(
      id: Value(id),
      emailEncrypted: Value(emailEncrypted),
      role: Value(role),
      jwtToken: jwtToken == null && nullToAbsent
          ? const Value.absent()
          : Value(jwtToken),
      refreshToken: refreshToken == null && nullToAbsent
          ? const Value.absent()
          : Value(refreshToken),
      displayNameEncrypted: displayNameEncrypted == null && nullToAbsent
          ? const Value.absent()
          : Value(displayNameEncrypted),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory UsersTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsersTableData(
      id: serializer.fromJson<String>(json['id']),
      emailEncrypted: serializer.fromJson<String>(json['emailEncrypted']),
      role: serializer.fromJson<UserRole>(json['role']),
      jwtToken: serializer.fromJson<String?>(json['jwtToken']),
      refreshToken: serializer.fromJson<String?>(json['refreshToken']),
      displayNameEncrypted:
          serializer.fromJson<String?>(json['displayNameEncrypted']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'emailEncrypted': serializer.toJson<String>(emailEncrypted),
      'role': serializer.toJson<UserRole>(role),
      'jwtToken': serializer.toJson<String?>(jwtToken),
      'refreshToken': serializer.toJson<String?>(refreshToken),
      'displayNameEncrypted': serializer.toJson<String?>(displayNameEncrypted),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UsersTableData copyWith(
          {String? id,
          String? emailEncrypted,
          UserRole? role,
          Value<String?> jwtToken = const Value.absent(),
          Value<String?> refreshToken = const Value.absent(),
          Value<String?> displayNameEncrypted = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      UsersTableData(
        id: id ?? this.id,
        emailEncrypted: emailEncrypted ?? this.emailEncrypted,
        role: role ?? this.role,
        jwtToken: jwtToken.present ? jwtToken.value : this.jwtToken,
        refreshToken:
            refreshToken.present ? refreshToken.value : this.refreshToken,
        displayNameEncrypted: displayNameEncrypted.present
            ? displayNameEncrypted.value
            : this.displayNameEncrypted,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  UsersTableData copyWithCompanion(UsersTableCompanion data) {
    return UsersTableData(
      id: data.id.present ? data.id.value : this.id,
      emailEncrypted: data.emailEncrypted.present
          ? data.emailEncrypted.value
          : this.emailEncrypted,
      role: data.role.present ? data.role.value : this.role,
      jwtToken: data.jwtToken.present ? data.jwtToken.value : this.jwtToken,
      refreshToken: data.refreshToken.present
          ? data.refreshToken.value
          : this.refreshToken,
      displayNameEncrypted: data.displayNameEncrypted.present
          ? data.displayNameEncrypted.value
          : this.displayNameEncrypted,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsersTableData(')
          ..write('id: $id, ')
          ..write('emailEncrypted: $emailEncrypted, ')
          ..write('role: $role, ')
          ..write('jwtToken: $jwtToken, ')
          ..write('refreshToken: $refreshToken, ')
          ..write('displayNameEncrypted: $displayNameEncrypted, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, emailEncrypted, role, jwtToken,
      refreshToken, displayNameEncrypted, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsersTableData &&
          other.id == this.id &&
          other.emailEncrypted == this.emailEncrypted &&
          other.role == this.role &&
          other.jwtToken == this.jwtToken &&
          other.refreshToken == this.refreshToken &&
          other.displayNameEncrypted == this.displayNameEncrypted &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class UsersTableCompanion extends UpdateCompanion<UsersTableData> {
  final Value<String> id;
  final Value<String> emailEncrypted;
  final Value<UserRole> role;
  final Value<String?> jwtToken;
  final Value<String?> refreshToken;
  final Value<String?> displayNameEncrypted;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const UsersTableCompanion({
    this.id = const Value.absent(),
    this.emailEncrypted = const Value.absent(),
    this.role = const Value.absent(),
    this.jwtToken = const Value.absent(),
    this.refreshToken = const Value.absent(),
    this.displayNameEncrypted = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsersTableCompanion.insert({
    required String id,
    required String emailEncrypted,
    required UserRole role,
    this.jwtToken = const Value.absent(),
    this.refreshToken = const Value.absent(),
    this.displayNameEncrypted = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        emailEncrypted = Value(emailEncrypted),
        role = Value(role);
  static Insertable<UsersTableData> custom({
    Expression<String>? id,
    Expression<String>? emailEncrypted,
    Expression<String>? role,
    Expression<String>? jwtToken,
    Expression<String>? refreshToken,
    Expression<String>? displayNameEncrypted,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (emailEncrypted != null) 'email_encrypted': emailEncrypted,
      if (role != null) 'role': role,
      if (jwtToken != null) 'jwt_token': jwtToken,
      if (refreshToken != null) 'refresh_token': refreshToken,
      if (displayNameEncrypted != null)
        'display_name_encrypted': displayNameEncrypted,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsersTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? emailEncrypted,
      Value<UserRole>? role,
      Value<String?>? jwtToken,
      Value<String?>? refreshToken,
      Value<String?>? displayNameEncrypted,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return UsersTableCompanion(
      id: id ?? this.id,
      emailEncrypted: emailEncrypted ?? this.emailEncrypted,
      role: role ?? this.role,
      jwtToken: jwtToken ?? this.jwtToken,
      refreshToken: refreshToken ?? this.refreshToken,
      displayNameEncrypted: displayNameEncrypted ?? this.displayNameEncrypted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (emailEncrypted.present) {
      map['email_encrypted'] = Variable<String>(emailEncrypted.value);
    }
    if (role.present) {
      map['role'] =
          Variable<String>($UsersTableTable.$converterrole.toSql(role.value));
    }
    if (jwtToken.present) {
      map['jwt_token'] = Variable<String>(jwtToken.value);
    }
    if (refreshToken.present) {
      map['refresh_token'] = Variable<String>(refreshToken.value);
    }
    if (displayNameEncrypted.present) {
      map['display_name_encrypted'] =
          Variable<String>(displayNameEncrypted.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsersTableCompanion(')
          ..write('id: $id, ')
          ..write('emailEncrypted: $emailEncrypted, ')
          ..write('role: $role, ')
          ..write('jwtToken: $jwtToken, ')
          ..write('refreshToken: $refreshToken, ')
          ..write('displayNameEncrypted: $displayNameEncrypted, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PatientsTableTable extends PatientsTable
    with TableInfo<$PatientsTableTable, PatientsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PatientsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES users (id)'));
  static const VerificationMeta _nameEncryptedMeta =
      const VerificationMeta('nameEncrypted');
  @override
  late final GeneratedColumn<String> nameEncrypted = GeneratedColumn<String>(
      'name_encrypted', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _phoneEncryptedMeta =
      const VerificationMeta('phoneEncrypted');
  @override
  late final GeneratedColumn<String> phoneEncrypted = GeneratedColumn<String>(
      'phone_encrypted', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dobEncryptedMeta =
      const VerificationMeta('dobEncrypted');
  @override
  late final GeneratedColumn<String> dobEncrypted = GeneratedColumn<String>(
      'dob_encrypted', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bmiMeta = const VerificationMeta('bmi');
  @override
  late final GeneratedColumn<double> bmi = GeneratedColumn<double>(
      'bmi', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _weightKgMeta =
      const VerificationMeta('weightKg');
  @override
  late final GeneratedColumn<double> weightKg = GeneratedColumn<double>(
      'weight_kg', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _heightCmMeta =
      const VerificationMeta('heightCm');
  @override
  late final GeneratedColumn<double> heightCm = GeneratedColumn<double>(
      'height_cm', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _comorbiditiesJsonMeta =
      const VerificationMeta('comorbiditiesJson');
  @override
  late final GeneratedColumn<String> comorbiditiesJson =
      GeneratedColumn<String>('comorbidities_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _allergiesJsonMeta =
      const VerificationMeta('allergiesJson');
  @override
  late final GeneratedColumn<String> allergiesJson = GeneratedColumn<String>(
      'allergies_json', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _previousSurgeriesJsonMeta =
      const VerificationMeta('previousSurgeriesJson');
  @override
  late final GeneratedColumn<String> previousSurgeriesJson =
      GeneratedColumn<String>('previous_surgeries_json', aliasedName, true,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('[]'));
  @override
  late final GeneratedColumnWithTypeConverter<LifecycleStage, String>
      lifecycleStage = GeneratedColumn<String>(
              'lifecycle_stage', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<LifecycleStage>(
              $PatientsTableTable.$converterlifecycleStage);
  @override
  late final GeneratedColumnWithTypeConverter<CandidacyStatus, String>
      candidacyStatus = GeneratedColumn<String>(
              'candidacy_status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<CandidacyStatus>(
              $PatientsTableTable.$convertercandidacyStatus);
  static const VerificationMeta _assignedDoctorIdMeta =
      const VerificationMeta('assignedDoctorId');
  @override
  late final GeneratedColumn<String> assignedDoctorId = GeneratedColumn<String>(
      'assigned_doctor_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _gamificationScoreMeta =
      const VerificationMeta('gamificationScore');
  @override
  late final GeneratedColumn<int> gamificationScore = GeneratedColumn<int>(
      'gamification_score', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _currentStreakMeta =
      const VerificationMeta('currentStreak');
  @override
  late final GeneratedColumn<int> currentStreak = GeneratedColumn<int>(
      'current_streak', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _longestStreakMeta =
      const VerificationMeta('longestStreak');
  @override
  late final GeneratedColumn<int> longestStreak = GeneratedColumn<int>(
      'longest_streak', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _badgesJsonMeta =
      const VerificationMeta('badgesJson');
  @override
  late final GeneratedColumn<String> badgesJson = GeneratedColumn<String>(
      'badges_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  @override
  late final GeneratedColumnWithTypeConverter<SyncStatus, String> syncStatus =
      GeneratedColumn<String>('sync_status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncStatus>($PatientsTableTable.$convertersyncStatus);
  static const VerificationMeta _versionNumberMeta =
      const VerificationMeta('versionNumber');
  @override
  late final GeneratedColumn<int> versionNumber = GeneratedColumn<int>(
      'version_number', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _lastSyncedAtMeta =
      const VerificationMeta('lastSyncedAt');
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
      'last_synced_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        userId,
        nameEncrypted,
        phoneEncrypted,
        dobEncrypted,
        bmi,
        weightKg,
        heightCm,
        comorbiditiesJson,
        allergiesJson,
        previousSurgeriesJson,
        lifecycleStage,
        candidacyStatus,
        assignedDoctorId,
        gamificationScore,
        currentStreak,
        longestStreak,
        badgesJson,
        syncStatus,
        versionNumber,
        updatedAt,
        lastSyncedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'patients';
  @override
  VerificationContext validateIntegrity(Insertable<PatientsTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('name_encrypted')) {
      context.handle(
          _nameEncryptedMeta,
          nameEncrypted.isAcceptableOrUnknown(
              data['name_encrypted']!, _nameEncryptedMeta));
    } else if (isInserting) {
      context.missing(_nameEncryptedMeta);
    }
    if (data.containsKey('phone_encrypted')) {
      context.handle(
          _phoneEncryptedMeta,
          phoneEncrypted.isAcceptableOrUnknown(
              data['phone_encrypted']!, _phoneEncryptedMeta));
    }
    if (data.containsKey('dob_encrypted')) {
      context.handle(
          _dobEncryptedMeta,
          dobEncrypted.isAcceptableOrUnknown(
              data['dob_encrypted']!, _dobEncryptedMeta));
    }
    if (data.containsKey('bmi')) {
      context.handle(
          _bmiMeta, bmi.isAcceptableOrUnknown(data['bmi']!, _bmiMeta));
    }
    if (data.containsKey('weight_kg')) {
      context.handle(_weightKgMeta,
          weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta));
    }
    if (data.containsKey('height_cm')) {
      context.handle(_heightCmMeta,
          heightCm.isAcceptableOrUnknown(data['height_cm']!, _heightCmMeta));
    }
    if (data.containsKey('comorbidities_json')) {
      context.handle(
          _comorbiditiesJsonMeta,
          comorbiditiesJson.isAcceptableOrUnknown(
              data['comorbidities_json']!, _comorbiditiesJsonMeta));
    }
    if (data.containsKey('allergies_json')) {
      context.handle(
          _allergiesJsonMeta,
          allergiesJson.isAcceptableOrUnknown(
              data['allergies_json']!, _allergiesJsonMeta));
    }
    if (data.containsKey('previous_surgeries_json')) {
      context.handle(
          _previousSurgeriesJsonMeta,
          previousSurgeriesJson.isAcceptableOrUnknown(
              data['previous_surgeries_json']!, _previousSurgeriesJsonMeta));
    }
    if (data.containsKey('assigned_doctor_id')) {
      context.handle(
          _assignedDoctorIdMeta,
          assignedDoctorId.isAcceptableOrUnknown(
              data['assigned_doctor_id']!, _assignedDoctorIdMeta));
    }
    if (data.containsKey('gamification_score')) {
      context.handle(
          _gamificationScoreMeta,
          gamificationScore.isAcceptableOrUnknown(
              data['gamification_score']!, _gamificationScoreMeta));
    }
    if (data.containsKey('current_streak')) {
      context.handle(
          _currentStreakMeta,
          currentStreak.isAcceptableOrUnknown(
              data['current_streak']!, _currentStreakMeta));
    }
    if (data.containsKey('longest_streak')) {
      context.handle(
          _longestStreakMeta,
          longestStreak.isAcceptableOrUnknown(
              data['longest_streak']!, _longestStreakMeta));
    }
    if (data.containsKey('badges_json')) {
      context.handle(
          _badgesJsonMeta,
          badgesJson.isAcceptableOrUnknown(
              data['badges_json']!, _badgesJsonMeta));
    }
    if (data.containsKey('version_number')) {
      context.handle(
          _versionNumberMeta,
          versionNumber.isAcceptableOrUnknown(
              data['version_number']!, _versionNumberMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
          _lastSyncedAtMeta,
          lastSyncedAt.isAcceptableOrUnknown(
              data['last_synced_at']!, _lastSyncedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PatientsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PatientsTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      nameEncrypted: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name_encrypted'])!,
      phoneEncrypted: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phone_encrypted']),
      dobEncrypted: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}dob_encrypted']),
      bmi: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}bmi']),
      weightKg: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}weight_kg']),
      heightCm: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}height_cm']),
      comorbiditiesJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}comorbidities_json']),
      allergiesJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}allergies_json']),
      previousSurgeriesJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}previous_surgeries_json']),
      lifecycleStage: $PatientsTableTable.$converterlifecycleStage.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}lifecycle_stage'])!),
      candidacyStatus: $PatientsTableTable.$convertercandidacyStatus.fromSql(
          attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}candidacy_status'])!),
      assignedDoctorId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}assigned_doctor_id']),
      gamificationScore: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}gamification_score'])!,
      currentStreak: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}current_streak'])!,
      longestStreak: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}longest_streak'])!,
      badgesJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}badges_json'])!,
      syncStatus: $PatientsTableTable.$convertersyncStatus.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}sync_status'])!),
      versionNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version_number'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_synced_at']),
    );
  }

  @override
  $PatientsTableTable createAlias(String alias) {
    return $PatientsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<LifecycleStage, String> $converterlifecycleStage =
      const LifecycleStageConverter();
  static TypeConverter<CandidacyStatus, String> $convertercandidacyStatus =
      const CandidacyStatusConverter();
  static TypeConverter<SyncStatus, String> $convertersyncStatus =
      const SyncStatusConverter();
}

class PatientsTableData extends DataClass
    implements Insertable<PatientsTableData> {
  final String id;
  final String userId;
  final String nameEncrypted;
  final String? phoneEncrypted;
  final String? dobEncrypted;
  final double? bmi;
  final double? weightKg;
  final double? heightCm;
  final String? comorbiditiesJson;
  final String? allergiesJson;
  final String? previousSurgeriesJson;
  final LifecycleStage lifecycleStage;
  final CandidacyStatus candidacyStatus;
  final String? assignedDoctorId;
  final int gamificationScore;
  final int currentStreak;
  final int longestStreak;
  final String badgesJson;
  final SyncStatus syncStatus;
  final int versionNumber;
  final DateTime updatedAt;
  final DateTime? lastSyncedAt;
  const PatientsTableData(
      {required this.id,
      required this.userId,
      required this.nameEncrypted,
      this.phoneEncrypted,
      this.dobEncrypted,
      this.bmi,
      this.weightKg,
      this.heightCm,
      this.comorbiditiesJson,
      this.allergiesJson,
      this.previousSurgeriesJson,
      required this.lifecycleStage,
      required this.candidacyStatus,
      this.assignedDoctorId,
      required this.gamificationScore,
      required this.currentStreak,
      required this.longestStreak,
      required this.badgesJson,
      required this.syncStatus,
      required this.versionNumber,
      required this.updatedAt,
      this.lastSyncedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['name_encrypted'] = Variable<String>(nameEncrypted);
    if (!nullToAbsent || phoneEncrypted != null) {
      map['phone_encrypted'] = Variable<String>(phoneEncrypted);
    }
    if (!nullToAbsent || dobEncrypted != null) {
      map['dob_encrypted'] = Variable<String>(dobEncrypted);
    }
    if (!nullToAbsent || bmi != null) {
      map['bmi'] = Variable<double>(bmi);
    }
    if (!nullToAbsent || weightKg != null) {
      map['weight_kg'] = Variable<double>(weightKg);
    }
    if (!nullToAbsent || heightCm != null) {
      map['height_cm'] = Variable<double>(heightCm);
    }
    if (!nullToAbsent || comorbiditiesJson != null) {
      map['comorbidities_json'] = Variable<String>(comorbiditiesJson);
    }
    if (!nullToAbsent || allergiesJson != null) {
      map['allergies_json'] = Variable<String>(allergiesJson);
    }
    if (!nullToAbsent || previousSurgeriesJson != null) {
      map['previous_surgeries_json'] = Variable<String>(previousSurgeriesJson);
    }
    {
      map['lifecycle_stage'] = Variable<String>(
          $PatientsTableTable.$converterlifecycleStage.toSql(lifecycleStage));
    }
    {
      map['candidacy_status'] = Variable<String>(
          $PatientsTableTable.$convertercandidacyStatus.toSql(candidacyStatus));
    }
    if (!nullToAbsent || assignedDoctorId != null) {
      map['assigned_doctor_id'] = Variable<String>(assignedDoctorId);
    }
    map['gamification_score'] = Variable<int>(gamificationScore);
    map['current_streak'] = Variable<int>(currentStreak);
    map['longest_streak'] = Variable<int>(longestStreak);
    map['badges_json'] = Variable<String>(badgesJson);
    {
      map['sync_status'] = Variable<String>(
          $PatientsTableTable.$convertersyncStatus.toSql(syncStatus));
    }
    map['version_number'] = Variable<int>(versionNumber);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    return map;
  }

  PatientsTableCompanion toCompanion(bool nullToAbsent) {
    return PatientsTableCompanion(
      id: Value(id),
      userId: Value(userId),
      nameEncrypted: Value(nameEncrypted),
      phoneEncrypted: phoneEncrypted == null && nullToAbsent
          ? const Value.absent()
          : Value(phoneEncrypted),
      dobEncrypted: dobEncrypted == null && nullToAbsent
          ? const Value.absent()
          : Value(dobEncrypted),
      bmi: bmi == null && nullToAbsent ? const Value.absent() : Value(bmi),
      weightKg: weightKg == null && nullToAbsent
          ? const Value.absent()
          : Value(weightKg),
      heightCm: heightCm == null && nullToAbsent
          ? const Value.absent()
          : Value(heightCm),
      comorbiditiesJson: comorbiditiesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(comorbiditiesJson),
      allergiesJson: allergiesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(allergiesJson),
      previousSurgeriesJson: previousSurgeriesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(previousSurgeriesJson),
      lifecycleStage: Value(lifecycleStage),
      candidacyStatus: Value(candidacyStatus),
      assignedDoctorId: assignedDoctorId == null && nullToAbsent
          ? const Value.absent()
          : Value(assignedDoctorId),
      gamificationScore: Value(gamificationScore),
      currentStreak: Value(currentStreak),
      longestStreak: Value(longestStreak),
      badgesJson: Value(badgesJson),
      syncStatus: Value(syncStatus),
      versionNumber: Value(versionNumber),
      updatedAt: Value(updatedAt),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
    );
  }

  factory PatientsTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PatientsTableData(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      nameEncrypted: serializer.fromJson<String>(json['nameEncrypted']),
      phoneEncrypted: serializer.fromJson<String?>(json['phoneEncrypted']),
      dobEncrypted: serializer.fromJson<String?>(json['dobEncrypted']),
      bmi: serializer.fromJson<double?>(json['bmi']),
      weightKg: serializer.fromJson<double?>(json['weightKg']),
      heightCm: serializer.fromJson<double?>(json['heightCm']),
      comorbiditiesJson:
          serializer.fromJson<String?>(json['comorbiditiesJson']),
      allergiesJson: serializer.fromJson<String?>(json['allergiesJson']),
      previousSurgeriesJson:
          serializer.fromJson<String?>(json['previousSurgeriesJson']),
      lifecycleStage:
          serializer.fromJson<LifecycleStage>(json['lifecycleStage']),
      candidacyStatus:
          serializer.fromJson<CandidacyStatus>(json['candidacyStatus']),
      assignedDoctorId: serializer.fromJson<String?>(json['assignedDoctorId']),
      gamificationScore: serializer.fromJson<int>(json['gamificationScore']),
      currentStreak: serializer.fromJson<int>(json['currentStreak']),
      longestStreak: serializer.fromJson<int>(json['longestStreak']),
      badgesJson: serializer.fromJson<String>(json['badgesJson']),
      syncStatus: serializer.fromJson<SyncStatus>(json['syncStatus']),
      versionNumber: serializer.fromJson<int>(json['versionNumber']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'nameEncrypted': serializer.toJson<String>(nameEncrypted),
      'phoneEncrypted': serializer.toJson<String?>(phoneEncrypted),
      'dobEncrypted': serializer.toJson<String?>(dobEncrypted),
      'bmi': serializer.toJson<double?>(bmi),
      'weightKg': serializer.toJson<double?>(weightKg),
      'heightCm': serializer.toJson<double?>(heightCm),
      'comorbiditiesJson': serializer.toJson<String?>(comorbiditiesJson),
      'allergiesJson': serializer.toJson<String?>(allergiesJson),
      'previousSurgeriesJson':
          serializer.toJson<String?>(previousSurgeriesJson),
      'lifecycleStage': serializer.toJson<LifecycleStage>(lifecycleStage),
      'candidacyStatus': serializer.toJson<CandidacyStatus>(candidacyStatus),
      'assignedDoctorId': serializer.toJson<String?>(assignedDoctorId),
      'gamificationScore': serializer.toJson<int>(gamificationScore),
      'currentStreak': serializer.toJson<int>(currentStreak),
      'longestStreak': serializer.toJson<int>(longestStreak),
      'badgesJson': serializer.toJson<String>(badgesJson),
      'syncStatus': serializer.toJson<SyncStatus>(syncStatus),
      'versionNumber': serializer.toJson<int>(versionNumber),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
    };
  }

  PatientsTableData copyWith(
          {String? id,
          String? userId,
          String? nameEncrypted,
          Value<String?> phoneEncrypted = const Value.absent(),
          Value<String?> dobEncrypted = const Value.absent(),
          Value<double?> bmi = const Value.absent(),
          Value<double?> weightKg = const Value.absent(),
          Value<double?> heightCm = const Value.absent(),
          Value<String?> comorbiditiesJson = const Value.absent(),
          Value<String?> allergiesJson = const Value.absent(),
          Value<String?> previousSurgeriesJson = const Value.absent(),
          LifecycleStage? lifecycleStage,
          CandidacyStatus? candidacyStatus,
          Value<String?> assignedDoctorId = const Value.absent(),
          int? gamificationScore,
          int? currentStreak,
          int? longestStreak,
          String? badgesJson,
          SyncStatus? syncStatus,
          int? versionNumber,
          DateTime? updatedAt,
          Value<DateTime?> lastSyncedAt = const Value.absent()}) =>
      PatientsTableData(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        nameEncrypted: nameEncrypted ?? this.nameEncrypted,
        phoneEncrypted:
            phoneEncrypted.present ? phoneEncrypted.value : this.phoneEncrypted,
        dobEncrypted:
            dobEncrypted.present ? dobEncrypted.value : this.dobEncrypted,
        bmi: bmi.present ? bmi.value : this.bmi,
        weightKg: weightKg.present ? weightKg.value : this.weightKg,
        heightCm: heightCm.present ? heightCm.value : this.heightCm,
        comorbiditiesJson: comorbiditiesJson.present
            ? comorbiditiesJson.value
            : this.comorbiditiesJson,
        allergiesJson:
            allergiesJson.present ? allergiesJson.value : this.allergiesJson,
        previousSurgeriesJson: previousSurgeriesJson.present
            ? previousSurgeriesJson.value
            : this.previousSurgeriesJson,
        lifecycleStage: lifecycleStage ?? this.lifecycleStage,
        candidacyStatus: candidacyStatus ?? this.candidacyStatus,
        assignedDoctorId: assignedDoctorId.present
            ? assignedDoctorId.value
            : this.assignedDoctorId,
        gamificationScore: gamificationScore ?? this.gamificationScore,
        currentStreak: currentStreak ?? this.currentStreak,
        longestStreak: longestStreak ?? this.longestStreak,
        badgesJson: badgesJson ?? this.badgesJson,
        syncStatus: syncStatus ?? this.syncStatus,
        versionNumber: versionNumber ?? this.versionNumber,
        updatedAt: updatedAt ?? this.updatedAt,
        lastSyncedAt:
            lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
      );
  PatientsTableData copyWithCompanion(PatientsTableCompanion data) {
    return PatientsTableData(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      nameEncrypted: data.nameEncrypted.present
          ? data.nameEncrypted.value
          : this.nameEncrypted,
      phoneEncrypted: data.phoneEncrypted.present
          ? data.phoneEncrypted.value
          : this.phoneEncrypted,
      dobEncrypted: data.dobEncrypted.present
          ? data.dobEncrypted.value
          : this.dobEncrypted,
      bmi: data.bmi.present ? data.bmi.value : this.bmi,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      heightCm: data.heightCm.present ? data.heightCm.value : this.heightCm,
      comorbiditiesJson: data.comorbiditiesJson.present
          ? data.comorbiditiesJson.value
          : this.comorbiditiesJson,
      allergiesJson: data.allergiesJson.present
          ? data.allergiesJson.value
          : this.allergiesJson,
      previousSurgeriesJson: data.previousSurgeriesJson.present
          ? data.previousSurgeriesJson.value
          : this.previousSurgeriesJson,
      lifecycleStage: data.lifecycleStage.present
          ? data.lifecycleStage.value
          : this.lifecycleStage,
      candidacyStatus: data.candidacyStatus.present
          ? data.candidacyStatus.value
          : this.candidacyStatus,
      assignedDoctorId: data.assignedDoctorId.present
          ? data.assignedDoctorId.value
          : this.assignedDoctorId,
      gamificationScore: data.gamificationScore.present
          ? data.gamificationScore.value
          : this.gamificationScore,
      currentStreak: data.currentStreak.present
          ? data.currentStreak.value
          : this.currentStreak,
      longestStreak: data.longestStreak.present
          ? data.longestStreak.value
          : this.longestStreak,
      badgesJson:
          data.badgesJson.present ? data.badgesJson.value : this.badgesJson,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      versionNumber: data.versionNumber.present
          ? data.versionNumber.value
          : this.versionNumber,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PatientsTableData(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('nameEncrypted: $nameEncrypted, ')
          ..write('phoneEncrypted: $phoneEncrypted, ')
          ..write('dobEncrypted: $dobEncrypted, ')
          ..write('bmi: $bmi, ')
          ..write('weightKg: $weightKg, ')
          ..write('heightCm: $heightCm, ')
          ..write('comorbiditiesJson: $comorbiditiesJson, ')
          ..write('allergiesJson: $allergiesJson, ')
          ..write('previousSurgeriesJson: $previousSurgeriesJson, ')
          ..write('lifecycleStage: $lifecycleStage, ')
          ..write('candidacyStatus: $candidacyStatus, ')
          ..write('assignedDoctorId: $assignedDoctorId, ')
          ..write('gamificationScore: $gamificationScore, ')
          ..write('currentStreak: $currentStreak, ')
          ..write('longestStreak: $longestStreak, ')
          ..write('badgesJson: $badgesJson, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('versionNumber: $versionNumber, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastSyncedAt: $lastSyncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        userId,
        nameEncrypted,
        phoneEncrypted,
        dobEncrypted,
        bmi,
        weightKg,
        heightCm,
        comorbiditiesJson,
        allergiesJson,
        previousSurgeriesJson,
        lifecycleStage,
        candidacyStatus,
        assignedDoctorId,
        gamificationScore,
        currentStreak,
        longestStreak,
        badgesJson,
        syncStatus,
        versionNumber,
        updatedAt,
        lastSyncedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PatientsTableData &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.nameEncrypted == this.nameEncrypted &&
          other.phoneEncrypted == this.phoneEncrypted &&
          other.dobEncrypted == this.dobEncrypted &&
          other.bmi == this.bmi &&
          other.weightKg == this.weightKg &&
          other.heightCm == this.heightCm &&
          other.comorbiditiesJson == this.comorbiditiesJson &&
          other.allergiesJson == this.allergiesJson &&
          other.previousSurgeriesJson == this.previousSurgeriesJson &&
          other.lifecycleStage == this.lifecycleStage &&
          other.candidacyStatus == this.candidacyStatus &&
          other.assignedDoctorId == this.assignedDoctorId &&
          other.gamificationScore == this.gamificationScore &&
          other.currentStreak == this.currentStreak &&
          other.longestStreak == this.longestStreak &&
          other.badgesJson == this.badgesJson &&
          other.syncStatus == this.syncStatus &&
          other.versionNumber == this.versionNumber &&
          other.updatedAt == this.updatedAt &&
          other.lastSyncedAt == this.lastSyncedAt);
}

class PatientsTableCompanion extends UpdateCompanion<PatientsTableData> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> nameEncrypted;
  final Value<String?> phoneEncrypted;
  final Value<String?> dobEncrypted;
  final Value<double?> bmi;
  final Value<double?> weightKg;
  final Value<double?> heightCm;
  final Value<String?> comorbiditiesJson;
  final Value<String?> allergiesJson;
  final Value<String?> previousSurgeriesJson;
  final Value<LifecycleStage> lifecycleStage;
  final Value<CandidacyStatus> candidacyStatus;
  final Value<String?> assignedDoctorId;
  final Value<int> gamificationScore;
  final Value<int> currentStreak;
  final Value<int> longestStreak;
  final Value<String> badgesJson;
  final Value<SyncStatus> syncStatus;
  final Value<int> versionNumber;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> lastSyncedAt;
  final Value<int> rowid;
  const PatientsTableCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.nameEncrypted = const Value.absent(),
    this.phoneEncrypted = const Value.absent(),
    this.dobEncrypted = const Value.absent(),
    this.bmi = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.comorbiditiesJson = const Value.absent(),
    this.allergiesJson = const Value.absent(),
    this.previousSurgeriesJson = const Value.absent(),
    this.lifecycleStage = const Value.absent(),
    this.candidacyStatus = const Value.absent(),
    this.assignedDoctorId = const Value.absent(),
    this.gamificationScore = const Value.absent(),
    this.currentStreak = const Value.absent(),
    this.longestStreak = const Value.absent(),
    this.badgesJson = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.versionNumber = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PatientsTableCompanion.insert({
    required String id,
    required String userId,
    required String nameEncrypted,
    this.phoneEncrypted = const Value.absent(),
    this.dobEncrypted = const Value.absent(),
    this.bmi = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.comorbiditiesJson = const Value.absent(),
    this.allergiesJson = const Value.absent(),
    this.previousSurgeriesJson = const Value.absent(),
    required LifecycleStage lifecycleStage,
    required CandidacyStatus candidacyStatus,
    this.assignedDoctorId = const Value.absent(),
    this.gamificationScore = const Value.absent(),
    this.currentStreak = const Value.absent(),
    this.longestStreak = const Value.absent(),
    this.badgesJson = const Value.absent(),
    required SyncStatus syncStatus,
    this.versionNumber = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        userId = Value(userId),
        nameEncrypted = Value(nameEncrypted),
        lifecycleStage = Value(lifecycleStage),
        candidacyStatus = Value(candidacyStatus),
        syncStatus = Value(syncStatus);
  static Insertable<PatientsTableData> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? nameEncrypted,
    Expression<String>? phoneEncrypted,
    Expression<String>? dobEncrypted,
    Expression<double>? bmi,
    Expression<double>? weightKg,
    Expression<double>? heightCm,
    Expression<String>? comorbiditiesJson,
    Expression<String>? allergiesJson,
    Expression<String>? previousSurgeriesJson,
    Expression<String>? lifecycleStage,
    Expression<String>? candidacyStatus,
    Expression<String>? assignedDoctorId,
    Expression<int>? gamificationScore,
    Expression<int>? currentStreak,
    Expression<int>? longestStreak,
    Expression<String>? badgesJson,
    Expression<String>? syncStatus,
    Expression<int>? versionNumber,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? lastSyncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (nameEncrypted != null) 'name_encrypted': nameEncrypted,
      if (phoneEncrypted != null) 'phone_encrypted': phoneEncrypted,
      if (dobEncrypted != null) 'dob_encrypted': dobEncrypted,
      if (bmi != null) 'bmi': bmi,
      if (weightKg != null) 'weight_kg': weightKg,
      if (heightCm != null) 'height_cm': heightCm,
      if (comorbiditiesJson != null) 'comorbidities_json': comorbiditiesJson,
      if (allergiesJson != null) 'allergies_json': allergiesJson,
      if (previousSurgeriesJson != null)
        'previous_surgeries_json': previousSurgeriesJson,
      if (lifecycleStage != null) 'lifecycle_stage': lifecycleStage,
      if (candidacyStatus != null) 'candidacy_status': candidacyStatus,
      if (assignedDoctorId != null) 'assigned_doctor_id': assignedDoctorId,
      if (gamificationScore != null) 'gamification_score': gamificationScore,
      if (currentStreak != null) 'current_streak': currentStreak,
      if (longestStreak != null) 'longest_streak': longestStreak,
      if (badgesJson != null) 'badges_json': badgesJson,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (versionNumber != null) 'version_number': versionNumber,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PatientsTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? userId,
      Value<String>? nameEncrypted,
      Value<String?>? phoneEncrypted,
      Value<String?>? dobEncrypted,
      Value<double?>? bmi,
      Value<double?>? weightKg,
      Value<double?>? heightCm,
      Value<String?>? comorbiditiesJson,
      Value<String?>? allergiesJson,
      Value<String?>? previousSurgeriesJson,
      Value<LifecycleStage>? lifecycleStage,
      Value<CandidacyStatus>? candidacyStatus,
      Value<String?>? assignedDoctorId,
      Value<int>? gamificationScore,
      Value<int>? currentStreak,
      Value<int>? longestStreak,
      Value<String>? badgesJson,
      Value<SyncStatus>? syncStatus,
      Value<int>? versionNumber,
      Value<DateTime>? updatedAt,
      Value<DateTime?>? lastSyncedAt,
      Value<int>? rowid}) {
    return PatientsTableCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      nameEncrypted: nameEncrypted ?? this.nameEncrypted,
      phoneEncrypted: phoneEncrypted ?? this.phoneEncrypted,
      dobEncrypted: dobEncrypted ?? this.dobEncrypted,
      bmi: bmi ?? this.bmi,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      comorbiditiesJson: comorbiditiesJson ?? this.comorbiditiesJson,
      allergiesJson: allergiesJson ?? this.allergiesJson,
      previousSurgeriesJson:
          previousSurgeriesJson ?? this.previousSurgeriesJson,
      lifecycleStage: lifecycleStage ?? this.lifecycleStage,
      candidacyStatus: candidacyStatus ?? this.candidacyStatus,
      assignedDoctorId: assignedDoctorId ?? this.assignedDoctorId,
      gamificationScore: gamificationScore ?? this.gamificationScore,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      badgesJson: badgesJson ?? this.badgesJson,
      syncStatus: syncStatus ?? this.syncStatus,
      versionNumber: versionNumber ?? this.versionNumber,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (nameEncrypted.present) {
      map['name_encrypted'] = Variable<String>(nameEncrypted.value);
    }
    if (phoneEncrypted.present) {
      map['phone_encrypted'] = Variable<String>(phoneEncrypted.value);
    }
    if (dobEncrypted.present) {
      map['dob_encrypted'] = Variable<String>(dobEncrypted.value);
    }
    if (bmi.present) {
      map['bmi'] = Variable<double>(bmi.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<double>(weightKg.value);
    }
    if (heightCm.present) {
      map['height_cm'] = Variable<double>(heightCm.value);
    }
    if (comorbiditiesJson.present) {
      map['comorbidities_json'] = Variable<String>(comorbiditiesJson.value);
    }
    if (allergiesJson.present) {
      map['allergies_json'] = Variable<String>(allergiesJson.value);
    }
    if (previousSurgeriesJson.present) {
      map['previous_surgeries_json'] =
          Variable<String>(previousSurgeriesJson.value);
    }
    if (lifecycleStage.present) {
      map['lifecycle_stage'] = Variable<String>($PatientsTableTable
          .$converterlifecycleStage
          .toSql(lifecycleStage.value));
    }
    if (candidacyStatus.present) {
      map['candidacy_status'] = Variable<String>($PatientsTableTable
          .$convertercandidacyStatus
          .toSql(candidacyStatus.value));
    }
    if (assignedDoctorId.present) {
      map['assigned_doctor_id'] = Variable<String>(assignedDoctorId.value);
    }
    if (gamificationScore.present) {
      map['gamification_score'] = Variable<int>(gamificationScore.value);
    }
    if (currentStreak.present) {
      map['current_streak'] = Variable<int>(currentStreak.value);
    }
    if (longestStreak.present) {
      map['longest_streak'] = Variable<int>(longestStreak.value);
    }
    if (badgesJson.present) {
      map['badges_json'] = Variable<String>(badgesJson.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(
          $PatientsTableTable.$convertersyncStatus.toSql(syncStatus.value));
    }
    if (versionNumber.present) {
      map['version_number'] = Variable<int>(versionNumber.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PatientsTableCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('nameEncrypted: $nameEncrypted, ')
          ..write('phoneEncrypted: $phoneEncrypted, ')
          ..write('dobEncrypted: $dobEncrypted, ')
          ..write('bmi: $bmi, ')
          ..write('weightKg: $weightKg, ')
          ..write('heightCm: $heightCm, ')
          ..write('comorbiditiesJson: $comorbiditiesJson, ')
          ..write('allergiesJson: $allergiesJson, ')
          ..write('previousSurgeriesJson: $previousSurgeriesJson, ')
          ..write('lifecycleStage: $lifecycleStage, ')
          ..write('candidacyStatus: $candidacyStatus, ')
          ..write('assignedDoctorId: $assignedDoctorId, ')
          ..write('gamificationScore: $gamificationScore, ')
          ..write('currentStreak: $currentStreak, ')
          ..write('longestStreak: $longestStreak, ')
          ..write('badgesJson: $badgesJson, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('versionNumber: $versionNumber, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClinicalRecordsTableTable extends ClinicalRecordsTable
    with TableInfo<$ClinicalRecordsTableTable, ClinicalRecordsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClinicalRecordsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patientIdMeta =
      const VerificationMeta('patientId');
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
      'patient_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES patients (id)'));
  @override
  late final GeneratedColumnWithTypeConverter<RecordType, String> recordType =
      GeneratedColumn<String>('record_type', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<RecordType>(
              $ClinicalRecordsTableTable.$converterrecordType);
  static const VerificationMeta _contentEncryptedMeta =
      const VerificationMeta('contentEncrypted');
  @override
  late final GeneratedColumn<String> contentEncrypted = GeneratedColumn<String>(
      'content_encrypted', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _summaryEncryptedMeta =
      const VerificationMeta('summaryEncrypted');
  @override
  late final GeneratedColumn<String> summaryEncrypted = GeneratedColumn<String>(
      'summary_encrypted', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _attachmentsJsonMeta =
      const VerificationMeta('attachmentsJson');
  @override
  late final GeneratedColumn<String> attachmentsJson = GeneratedColumn<String>(
      'attachments_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdByDoctorIdMeta =
      const VerificationMeta('createdByDoctorId');
  @override
  late final GeneratedColumn<String> createdByDoctorId =
      GeneratedColumn<String>('created_by_doctor_id', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _recordDateMeta =
      const VerificationMeta('recordDate');
  @override
  late final GeneratedColumn<DateTime> recordDate = GeneratedColumn<DateTime>(
      'record_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<SyncStatus, String> syncStatus =
      GeneratedColumn<String>('sync_status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncStatus>(
              $ClinicalRecordsTableTable.$convertersyncStatus);
  static const VerificationMeta _versionNumberMeta =
      const VerificationMeta('versionNumber');
  @override
  late final GeneratedColumn<int> versionNumber = GeneratedColumn<int>(
      'version_number', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        patientId,
        recordType,
        contentEncrypted,
        summaryEncrypted,
        attachmentsJson,
        createdByDoctorId,
        recordDate,
        syncStatus,
        versionNumber,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clinical_records';
  @override
  VerificationContext validateIntegrity(
      Insertable<ClinicalRecordsTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(_patientIdMeta,
          patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta));
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('content_encrypted')) {
      context.handle(
          _contentEncryptedMeta,
          contentEncrypted.isAcceptableOrUnknown(
              data['content_encrypted']!, _contentEncryptedMeta));
    } else if (isInserting) {
      context.missing(_contentEncryptedMeta);
    }
    if (data.containsKey('summary_encrypted')) {
      context.handle(
          _summaryEncryptedMeta,
          summaryEncrypted.isAcceptableOrUnknown(
              data['summary_encrypted']!, _summaryEncryptedMeta));
    }
    if (data.containsKey('attachments_json')) {
      context.handle(
          _attachmentsJsonMeta,
          attachmentsJson.isAcceptableOrUnknown(
              data['attachments_json']!, _attachmentsJsonMeta));
    }
    if (data.containsKey('created_by_doctor_id')) {
      context.handle(
          _createdByDoctorIdMeta,
          createdByDoctorId.isAcceptableOrUnknown(
              data['created_by_doctor_id']!, _createdByDoctorIdMeta));
    }
    if (data.containsKey('record_date')) {
      context.handle(
          _recordDateMeta,
          recordDate.isAcceptableOrUnknown(
              data['record_date']!, _recordDateMeta));
    } else if (isInserting) {
      context.missing(_recordDateMeta);
    }
    if (data.containsKey('version_number')) {
      context.handle(
          _versionNumberMeta,
          versionNumber.isAcceptableOrUnknown(
              data['version_number']!, _versionNumberMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ClinicalRecordsTableData map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClinicalRecordsTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      patientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}patient_id'])!,
      recordType: $ClinicalRecordsTableTable.$converterrecordType.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}record_type'])!),
      contentEncrypted: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}content_encrypted'])!,
      summaryEncrypted: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}summary_encrypted']),
      attachmentsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}attachments_json']),
      createdByDoctorId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}created_by_doctor_id']),
      recordDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}record_date'])!,
      syncStatus: $ClinicalRecordsTableTable.$convertersyncStatus.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}sync_status'])!),
      versionNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version_number'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ClinicalRecordsTableTable createAlias(String alias) {
    return $ClinicalRecordsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<RecordType, String> $converterrecordType =
      const RecordTypeConverter();
  static TypeConverter<SyncStatus, String> $convertersyncStatus =
      const SyncStatusConverter();
}

class ClinicalRecordsTableData extends DataClass
    implements Insertable<ClinicalRecordsTableData> {
  final String id;
  final String patientId;
  final RecordType recordType;
  final String contentEncrypted;
  final String? summaryEncrypted;
  final String? attachmentsJson;
  final String? createdByDoctorId;
  final DateTime recordDate;
  final SyncStatus syncStatus;
  final int versionNumber;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ClinicalRecordsTableData(
      {required this.id,
      required this.patientId,
      required this.recordType,
      required this.contentEncrypted,
      this.summaryEncrypted,
      this.attachmentsJson,
      this.createdByDoctorId,
      required this.recordDate,
      required this.syncStatus,
      required this.versionNumber,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    {
      map['record_type'] = Variable<String>(
          $ClinicalRecordsTableTable.$converterrecordType.toSql(recordType));
    }
    map['content_encrypted'] = Variable<String>(contentEncrypted);
    if (!nullToAbsent || summaryEncrypted != null) {
      map['summary_encrypted'] = Variable<String>(summaryEncrypted);
    }
    if (!nullToAbsent || attachmentsJson != null) {
      map['attachments_json'] = Variable<String>(attachmentsJson);
    }
    if (!nullToAbsent || createdByDoctorId != null) {
      map['created_by_doctor_id'] = Variable<String>(createdByDoctorId);
    }
    map['record_date'] = Variable<DateTime>(recordDate);
    {
      map['sync_status'] = Variable<String>(
          $ClinicalRecordsTableTable.$convertersyncStatus.toSql(syncStatus));
    }
    map['version_number'] = Variable<int>(versionNumber);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ClinicalRecordsTableCompanion toCompanion(bool nullToAbsent) {
    return ClinicalRecordsTableCompanion(
      id: Value(id),
      patientId: Value(patientId),
      recordType: Value(recordType),
      contentEncrypted: Value(contentEncrypted),
      summaryEncrypted: summaryEncrypted == null && nullToAbsent
          ? const Value.absent()
          : Value(summaryEncrypted),
      attachmentsJson: attachmentsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(attachmentsJson),
      createdByDoctorId: createdByDoctorId == null && nullToAbsent
          ? const Value.absent()
          : Value(createdByDoctorId),
      recordDate: Value(recordDate),
      syncStatus: Value(syncStatus),
      versionNumber: Value(versionNumber),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ClinicalRecordsTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClinicalRecordsTableData(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      recordType: serializer.fromJson<RecordType>(json['recordType']),
      contentEncrypted: serializer.fromJson<String>(json['contentEncrypted']),
      summaryEncrypted: serializer.fromJson<String?>(json['summaryEncrypted']),
      attachmentsJson: serializer.fromJson<String?>(json['attachmentsJson']),
      createdByDoctorId:
          serializer.fromJson<String?>(json['createdByDoctorId']),
      recordDate: serializer.fromJson<DateTime>(json['recordDate']),
      syncStatus: serializer.fromJson<SyncStatus>(json['syncStatus']),
      versionNumber: serializer.fromJson<int>(json['versionNumber']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'recordType': serializer.toJson<RecordType>(recordType),
      'contentEncrypted': serializer.toJson<String>(contentEncrypted),
      'summaryEncrypted': serializer.toJson<String?>(summaryEncrypted),
      'attachmentsJson': serializer.toJson<String?>(attachmentsJson),
      'createdByDoctorId': serializer.toJson<String?>(createdByDoctorId),
      'recordDate': serializer.toJson<DateTime>(recordDate),
      'syncStatus': serializer.toJson<SyncStatus>(syncStatus),
      'versionNumber': serializer.toJson<int>(versionNumber),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ClinicalRecordsTableData copyWith(
          {String? id,
          String? patientId,
          RecordType? recordType,
          String? contentEncrypted,
          Value<String?> summaryEncrypted = const Value.absent(),
          Value<String?> attachmentsJson = const Value.absent(),
          Value<String?> createdByDoctorId = const Value.absent(),
          DateTime? recordDate,
          SyncStatus? syncStatus,
          int? versionNumber,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      ClinicalRecordsTableData(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        recordType: recordType ?? this.recordType,
        contentEncrypted: contentEncrypted ?? this.contentEncrypted,
        summaryEncrypted: summaryEncrypted.present
            ? summaryEncrypted.value
            : this.summaryEncrypted,
        attachmentsJson: attachmentsJson.present
            ? attachmentsJson.value
            : this.attachmentsJson,
        createdByDoctorId: createdByDoctorId.present
            ? createdByDoctorId.value
            : this.createdByDoctorId,
        recordDate: recordDate ?? this.recordDate,
        syncStatus: syncStatus ?? this.syncStatus,
        versionNumber: versionNumber ?? this.versionNumber,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ClinicalRecordsTableData copyWithCompanion(
      ClinicalRecordsTableCompanion data) {
    return ClinicalRecordsTableData(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      recordType:
          data.recordType.present ? data.recordType.value : this.recordType,
      contentEncrypted: data.contentEncrypted.present
          ? data.contentEncrypted.value
          : this.contentEncrypted,
      summaryEncrypted: data.summaryEncrypted.present
          ? data.summaryEncrypted.value
          : this.summaryEncrypted,
      attachmentsJson: data.attachmentsJson.present
          ? data.attachmentsJson.value
          : this.attachmentsJson,
      createdByDoctorId: data.createdByDoctorId.present
          ? data.createdByDoctorId.value
          : this.createdByDoctorId,
      recordDate:
          data.recordDate.present ? data.recordDate.value : this.recordDate,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      versionNumber: data.versionNumber.present
          ? data.versionNumber.value
          : this.versionNumber,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClinicalRecordsTableData(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('recordType: $recordType, ')
          ..write('contentEncrypted: $contentEncrypted, ')
          ..write('summaryEncrypted: $summaryEncrypted, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('createdByDoctorId: $createdByDoctorId, ')
          ..write('recordDate: $recordDate, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('versionNumber: $versionNumber, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      patientId,
      recordType,
      contentEncrypted,
      summaryEncrypted,
      attachmentsJson,
      createdByDoctorId,
      recordDate,
      syncStatus,
      versionNumber,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClinicalRecordsTableData &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.recordType == this.recordType &&
          other.contentEncrypted == this.contentEncrypted &&
          other.summaryEncrypted == this.summaryEncrypted &&
          other.attachmentsJson == this.attachmentsJson &&
          other.createdByDoctorId == this.createdByDoctorId &&
          other.recordDate == this.recordDate &&
          other.syncStatus == this.syncStatus &&
          other.versionNumber == this.versionNumber &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ClinicalRecordsTableCompanion
    extends UpdateCompanion<ClinicalRecordsTableData> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<RecordType> recordType;
  final Value<String> contentEncrypted;
  final Value<String?> summaryEncrypted;
  final Value<String?> attachmentsJson;
  final Value<String?> createdByDoctorId;
  final Value<DateTime> recordDate;
  final Value<SyncStatus> syncStatus;
  final Value<int> versionNumber;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ClinicalRecordsTableCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.recordType = const Value.absent(),
    this.contentEncrypted = const Value.absent(),
    this.summaryEncrypted = const Value.absent(),
    this.attachmentsJson = const Value.absent(),
    this.createdByDoctorId = const Value.absent(),
    this.recordDate = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.versionNumber = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClinicalRecordsTableCompanion.insert({
    required String id,
    required String patientId,
    required RecordType recordType,
    required String contentEncrypted,
    this.summaryEncrypted = const Value.absent(),
    this.attachmentsJson = const Value.absent(),
    this.createdByDoctorId = const Value.absent(),
    required DateTime recordDate,
    required SyncStatus syncStatus,
    this.versionNumber = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        patientId = Value(patientId),
        recordType = Value(recordType),
        contentEncrypted = Value(contentEncrypted),
        recordDate = Value(recordDate),
        syncStatus = Value(syncStatus);
  static Insertable<ClinicalRecordsTableData> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<String>? recordType,
    Expression<String>? contentEncrypted,
    Expression<String>? summaryEncrypted,
    Expression<String>? attachmentsJson,
    Expression<String>? createdByDoctorId,
    Expression<DateTime>? recordDate,
    Expression<String>? syncStatus,
    Expression<int>? versionNumber,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (recordType != null) 'record_type': recordType,
      if (contentEncrypted != null) 'content_encrypted': contentEncrypted,
      if (summaryEncrypted != null) 'summary_encrypted': summaryEncrypted,
      if (attachmentsJson != null) 'attachments_json': attachmentsJson,
      if (createdByDoctorId != null) 'created_by_doctor_id': createdByDoctorId,
      if (recordDate != null) 'record_date': recordDate,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (versionNumber != null) 'version_number': versionNumber,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClinicalRecordsTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? patientId,
      Value<RecordType>? recordType,
      Value<String>? contentEncrypted,
      Value<String?>? summaryEncrypted,
      Value<String?>? attachmentsJson,
      Value<String?>? createdByDoctorId,
      Value<DateTime>? recordDate,
      Value<SyncStatus>? syncStatus,
      Value<int>? versionNumber,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return ClinicalRecordsTableCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      recordType: recordType ?? this.recordType,
      contentEncrypted: contentEncrypted ?? this.contentEncrypted,
      summaryEncrypted: summaryEncrypted ?? this.summaryEncrypted,
      attachmentsJson: attachmentsJson ?? this.attachmentsJson,
      createdByDoctorId: createdByDoctorId ?? this.createdByDoctorId,
      recordDate: recordDate ?? this.recordDate,
      syncStatus: syncStatus ?? this.syncStatus,
      versionNumber: versionNumber ?? this.versionNumber,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (recordType.present) {
      map['record_type'] = Variable<String>($ClinicalRecordsTableTable
          .$converterrecordType
          .toSql(recordType.value));
    }
    if (contentEncrypted.present) {
      map['content_encrypted'] = Variable<String>(contentEncrypted.value);
    }
    if (summaryEncrypted.present) {
      map['summary_encrypted'] = Variable<String>(summaryEncrypted.value);
    }
    if (attachmentsJson.present) {
      map['attachments_json'] = Variable<String>(attachmentsJson.value);
    }
    if (createdByDoctorId.present) {
      map['created_by_doctor_id'] = Variable<String>(createdByDoctorId.value);
    }
    if (recordDate.present) {
      map['record_date'] = Variable<DateTime>(recordDate.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>($ClinicalRecordsTableTable
          .$convertersyncStatus
          .toSql(syncStatus.value));
    }
    if (versionNumber.present) {
      map['version_number'] = Variable<int>(versionNumber.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClinicalRecordsTableCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('recordType: $recordType, ')
          ..write('contentEncrypted: $contentEncrypted, ')
          ..write('summaryEncrypted: $summaryEncrypted, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('createdByDoctorId: $createdByDoctorId, ')
          ..write('recordDate: $recordDate, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('versionNumber: $versionNumber, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppointmentsTableTable extends AppointmentsTable
    with TableInfo<$AppointmentsTableTable, AppointmentsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppointmentsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patientIdMeta =
      const VerificationMeta('patientId');
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
      'patient_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES patients (id)'));
  static const VerificationMeta _doctorIdMeta =
      const VerificationMeta('doctorId');
  @override
  late final GeneratedColumn<String> doctorId = GeneratedColumn<String>(
      'doctor_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _scheduledAtMeta =
      const VerificationMeta('scheduledAt');
  @override
  late final GeneratedColumn<DateTime> scheduledAt = GeneratedColumn<DateTime>(
      'scheduled_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _durationMinutesMeta =
      const VerificationMeta('durationMinutes');
  @override
  late final GeneratedColumn<int> durationMinutes = GeneratedColumn<int>(
      'duration_minutes', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(30));
  static const VerificationMeta _appointmentTypeMeta =
      const VerificationMeta('appointmentType');
  @override
  late final GeneratedColumn<String> appointmentType = GeneratedColumn<String>(
      'appointment_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<AppointmentStatus, String>
      status = GeneratedColumn<String>('status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<AppointmentStatus>(
              $AppointmentsTableTable.$converterstatus);
  static const VerificationMeta _notesEncryptedMeta =
      const VerificationMeta('notesEncrypted');
  @override
  late final GeneratedColumn<String> notesEncrypted = GeneratedColumn<String>(
      'notes_encrypted', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _locationOrLinkMeta =
      const VerificationMeta('locationOrLink');
  @override
  late final GeneratedColumn<String> locationOrLink = GeneratedColumn<String>(
      'location_or_link', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<SyncStatus, String> syncStatus =
      GeneratedColumn<String>('sync_status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncStatus>(
              $AppointmentsTableTable.$convertersyncStatus);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        patientId,
        doctorId,
        scheduledAt,
        durationMinutes,
        appointmentType,
        status,
        notesEncrypted,
        locationOrLink,
        syncStatus,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appointments';
  @override
  VerificationContext validateIntegrity(
      Insertable<AppointmentsTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(_patientIdMeta,
          patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta));
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('doctor_id')) {
      context.handle(_doctorIdMeta,
          doctorId.isAcceptableOrUnknown(data['doctor_id']!, _doctorIdMeta));
    } else if (isInserting) {
      context.missing(_doctorIdMeta);
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(
          _scheduledAtMeta,
          scheduledAt.isAcceptableOrUnknown(
              data['scheduled_at']!, _scheduledAtMeta));
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    if (data.containsKey('duration_minutes')) {
      context.handle(
          _durationMinutesMeta,
          durationMinutes.isAcceptableOrUnknown(
              data['duration_minutes']!, _durationMinutesMeta));
    }
    if (data.containsKey('appointment_type')) {
      context.handle(
          _appointmentTypeMeta,
          appointmentType.isAcceptableOrUnknown(
              data['appointment_type']!, _appointmentTypeMeta));
    } else if (isInserting) {
      context.missing(_appointmentTypeMeta);
    }
    if (data.containsKey('notes_encrypted')) {
      context.handle(
          _notesEncryptedMeta,
          notesEncrypted.isAcceptableOrUnknown(
              data['notes_encrypted']!, _notesEncryptedMeta));
    }
    if (data.containsKey('location_or_link')) {
      context.handle(
          _locationOrLinkMeta,
          locationOrLink.isAcceptableOrUnknown(
              data['location_or_link']!, _locationOrLinkMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppointmentsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppointmentsTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      patientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}patient_id'])!,
      doctorId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}doctor_id'])!,
      scheduledAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}scheduled_at'])!,
      durationMinutes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_minutes'])!,
      appointmentType: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}appointment_type'])!,
      status: $AppointmentsTableTable.$converterstatus.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!),
      notesEncrypted: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes_encrypted']),
      locationOrLink: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}location_or_link']),
      syncStatus: $AppointmentsTableTable.$convertersyncStatus.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}sync_status'])!),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $AppointmentsTableTable createAlias(String alias) {
    return $AppointmentsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<AppointmentStatus, String> $converterstatus =
      const AppointmentStatusConverter();
  static TypeConverter<SyncStatus, String> $convertersyncStatus =
      const SyncStatusConverter();
}

class AppointmentsTableData extends DataClass
    implements Insertable<AppointmentsTableData> {
  final String id;
  final String patientId;
  final String doctorId;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String appointmentType;
  final AppointmentStatus status;
  final String? notesEncrypted;
  final String? locationOrLink;
  final SyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  const AppointmentsTableData(
      {required this.id,
      required this.patientId,
      required this.doctorId,
      required this.scheduledAt,
      required this.durationMinutes,
      required this.appointmentType,
      required this.status,
      this.notesEncrypted,
      this.locationOrLink,
      required this.syncStatus,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['doctor_id'] = Variable<String>(doctorId);
    map['scheduled_at'] = Variable<DateTime>(scheduledAt);
    map['duration_minutes'] = Variable<int>(durationMinutes);
    map['appointment_type'] = Variable<String>(appointmentType);
    {
      map['status'] = Variable<String>(
          $AppointmentsTableTable.$converterstatus.toSql(status));
    }
    if (!nullToAbsent || notesEncrypted != null) {
      map['notes_encrypted'] = Variable<String>(notesEncrypted);
    }
    if (!nullToAbsent || locationOrLink != null) {
      map['location_or_link'] = Variable<String>(locationOrLink);
    }
    {
      map['sync_status'] = Variable<String>(
          $AppointmentsTableTable.$convertersyncStatus.toSql(syncStatus));
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AppointmentsTableCompanion toCompanion(bool nullToAbsent) {
    return AppointmentsTableCompanion(
      id: Value(id),
      patientId: Value(patientId),
      doctorId: Value(doctorId),
      scheduledAt: Value(scheduledAt),
      durationMinutes: Value(durationMinutes),
      appointmentType: Value(appointmentType),
      status: Value(status),
      notesEncrypted: notesEncrypted == null && nullToAbsent
          ? const Value.absent()
          : Value(notesEncrypted),
      locationOrLink: locationOrLink == null && nullToAbsent
          ? const Value.absent()
          : Value(locationOrLink),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppointmentsTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppointmentsTableData(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      doctorId: serializer.fromJson<String>(json['doctorId']),
      scheduledAt: serializer.fromJson<DateTime>(json['scheduledAt']),
      durationMinutes: serializer.fromJson<int>(json['durationMinutes']),
      appointmentType: serializer.fromJson<String>(json['appointmentType']),
      status: serializer.fromJson<AppointmentStatus>(json['status']),
      notesEncrypted: serializer.fromJson<String?>(json['notesEncrypted']),
      locationOrLink: serializer.fromJson<String?>(json['locationOrLink']),
      syncStatus: serializer.fromJson<SyncStatus>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'doctorId': serializer.toJson<String>(doctorId),
      'scheduledAt': serializer.toJson<DateTime>(scheduledAt),
      'durationMinutes': serializer.toJson<int>(durationMinutes),
      'appointmentType': serializer.toJson<String>(appointmentType),
      'status': serializer.toJson<AppointmentStatus>(status),
      'notesEncrypted': serializer.toJson<String?>(notesEncrypted),
      'locationOrLink': serializer.toJson<String?>(locationOrLink),
      'syncStatus': serializer.toJson<SyncStatus>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AppointmentsTableData copyWith(
          {String? id,
          String? patientId,
          String? doctorId,
          DateTime? scheduledAt,
          int? durationMinutes,
          String? appointmentType,
          AppointmentStatus? status,
          Value<String?> notesEncrypted = const Value.absent(),
          Value<String?> locationOrLink = const Value.absent(),
          SyncStatus? syncStatus,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      AppointmentsTableData(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        doctorId: doctorId ?? this.doctorId,
        scheduledAt: scheduledAt ?? this.scheduledAt,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        appointmentType: appointmentType ?? this.appointmentType,
        status: status ?? this.status,
        notesEncrypted:
            notesEncrypted.present ? notesEncrypted.value : this.notesEncrypted,
        locationOrLink:
            locationOrLink.present ? locationOrLink.value : this.locationOrLink,
        syncStatus: syncStatus ?? this.syncStatus,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppointmentsTableData copyWithCompanion(AppointmentsTableCompanion data) {
    return AppointmentsTableData(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      doctorId: data.doctorId.present ? data.doctorId.value : this.doctorId,
      scheduledAt:
          data.scheduledAt.present ? data.scheduledAt.value : this.scheduledAt,
      durationMinutes: data.durationMinutes.present
          ? data.durationMinutes.value
          : this.durationMinutes,
      appointmentType: data.appointmentType.present
          ? data.appointmentType.value
          : this.appointmentType,
      status: data.status.present ? data.status.value : this.status,
      notesEncrypted: data.notesEncrypted.present
          ? data.notesEncrypted.value
          : this.notesEncrypted,
      locationOrLink: data.locationOrLink.present
          ? data.locationOrLink.value
          : this.locationOrLink,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppointmentsTableData(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('doctorId: $doctorId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('durationMinutes: $durationMinutes, ')
          ..write('appointmentType: $appointmentType, ')
          ..write('status: $status, ')
          ..write('notesEncrypted: $notesEncrypted, ')
          ..write('locationOrLink: $locationOrLink, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      patientId,
      doctorId,
      scheduledAt,
      durationMinutes,
      appointmentType,
      status,
      notesEncrypted,
      locationOrLink,
      syncStatus,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppointmentsTableData &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.doctorId == this.doctorId &&
          other.scheduledAt == this.scheduledAt &&
          other.durationMinutes == this.durationMinutes &&
          other.appointmentType == this.appointmentType &&
          other.status == this.status &&
          other.notesEncrypted == this.notesEncrypted &&
          other.locationOrLink == this.locationOrLink &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class AppointmentsTableCompanion
    extends UpdateCompanion<AppointmentsTableData> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<String> doctorId;
  final Value<DateTime> scheduledAt;
  final Value<int> durationMinutes;
  final Value<String> appointmentType;
  final Value<AppointmentStatus> status;
  final Value<String?> notesEncrypted;
  final Value<String?> locationOrLink;
  final Value<SyncStatus> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AppointmentsTableCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.doctorId = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.durationMinutes = const Value.absent(),
    this.appointmentType = const Value.absent(),
    this.status = const Value.absent(),
    this.notesEncrypted = const Value.absent(),
    this.locationOrLink = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppointmentsTableCompanion.insert({
    required String id,
    required String patientId,
    required String doctorId,
    required DateTime scheduledAt,
    this.durationMinutes = const Value.absent(),
    required String appointmentType,
    required AppointmentStatus status,
    this.notesEncrypted = const Value.absent(),
    this.locationOrLink = const Value.absent(),
    required SyncStatus syncStatus,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        patientId = Value(patientId),
        doctorId = Value(doctorId),
        scheduledAt = Value(scheduledAt),
        appointmentType = Value(appointmentType),
        status = Value(status),
        syncStatus = Value(syncStatus);
  static Insertable<AppointmentsTableData> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<String>? doctorId,
    Expression<DateTime>? scheduledAt,
    Expression<int>? durationMinutes,
    Expression<String>? appointmentType,
    Expression<String>? status,
    Expression<String>? notesEncrypted,
    Expression<String>? locationOrLink,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (doctorId != null) 'doctor_id': doctorId,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
      if (appointmentType != null) 'appointment_type': appointmentType,
      if (status != null) 'status': status,
      if (notesEncrypted != null) 'notes_encrypted': notesEncrypted,
      if (locationOrLink != null) 'location_or_link': locationOrLink,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppointmentsTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? patientId,
      Value<String>? doctorId,
      Value<DateTime>? scheduledAt,
      Value<int>? durationMinutes,
      Value<String>? appointmentType,
      Value<AppointmentStatus>? status,
      Value<String?>? notesEncrypted,
      Value<String?>? locationOrLink,
      Value<SyncStatus>? syncStatus,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return AppointmentsTableCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      doctorId: doctorId ?? this.doctorId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      appointmentType: appointmentType ?? this.appointmentType,
      status: status ?? this.status,
      notesEncrypted: notesEncrypted ?? this.notesEncrypted,
      locationOrLink: locationOrLink ?? this.locationOrLink,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (doctorId.present) {
      map['doctor_id'] = Variable<String>(doctorId.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<DateTime>(scheduledAt.value);
    }
    if (durationMinutes.present) {
      map['duration_minutes'] = Variable<int>(durationMinutes.value);
    }
    if (appointmentType.present) {
      map['appointment_type'] = Variable<String>(appointmentType.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
          $AppointmentsTableTable.$converterstatus.toSql(status.value));
    }
    if (notesEncrypted.present) {
      map['notes_encrypted'] = Variable<String>(notesEncrypted.value);
    }
    if (locationOrLink.present) {
      map['location_or_link'] = Variable<String>(locationOrLink.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(
          $AppointmentsTableTable.$convertersyncStatus.toSql(syncStatus.value));
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppointmentsTableCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('doctorId: $doctorId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('durationMinutes: $durationMinutes, ')
          ..write('appointmentType: $appointmentType, ')
          ..write('status: $status, ')
          ..write('notesEncrypted: $notesEncrypted, ')
          ..write('locationOrLink: $locationOrLink, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FollowUpMilestonesTableTable extends FollowUpMilestonesTable
    with TableInfo<$FollowUpMilestonesTableTable, FollowUpMilestonesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FollowUpMilestonesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patientIdMeta =
      const VerificationMeta('patientId');
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
      'patient_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES patients (id)'));
  static const VerificationMeta _monthNumberMeta =
      const VerificationMeta('monthNumber');
  @override
  late final GeneratedColumn<int> monthNumber = GeneratedColumn<int>(
      'month_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _dueDateMeta =
      const VerificationMeta('dueDate');
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
      'due_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _completedAtMeta =
      const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
      'completed_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _checklistJsonMeta =
      const VerificationMeta('checklistJson');
  @override
  late final GeneratedColumn<String> checklistJson = GeneratedColumn<String>(
      'checklist_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _symptomsJsonMeta =
      const VerificationMeta('symptomsJson');
  @override
  late final GeneratedColumn<String> symptomsJson = GeneratedColumn<String>(
      'symptoms_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _weightAtMilestoneMeta =
      const VerificationMeta('weightAtMilestone');
  @override
  late final GeneratedColumn<double> weightAtMilestone =
      GeneratedColumn<double>('weight_at_milestone', aliasedName, true,
          type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  @override
  late final GeneratedColumnWithTypeConverter<SyncStatus, String> syncStatus =
      GeneratedColumn<String>('sync_status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncStatus>(
              $FollowUpMilestonesTableTable.$convertersyncStatus);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        patientId,
        monthNumber,
        dueDate,
        completedAt,
        checklistJson,
        symptomsJson,
        weightAtMilestone,
        status,
        syncStatus,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'followup_milestones';
  @override
  VerificationContext validateIntegrity(
      Insertable<FollowUpMilestonesTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(_patientIdMeta,
          patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta));
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('month_number')) {
      context.handle(
          _monthNumberMeta,
          monthNumber.isAcceptableOrUnknown(
              data['month_number']!, _monthNumberMeta));
    } else if (isInserting) {
      context.missing(_monthNumberMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(_dueDateMeta,
          dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta));
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
          _completedAtMeta,
          completedAt.isAcceptableOrUnknown(
              data['completed_at']!, _completedAtMeta));
    }
    if (data.containsKey('checklist_json')) {
      context.handle(
          _checklistJsonMeta,
          checklistJson.isAcceptableOrUnknown(
              data['checklist_json']!, _checklistJsonMeta));
    }
    if (data.containsKey('symptoms_json')) {
      context.handle(
          _symptomsJsonMeta,
          symptomsJson.isAcceptableOrUnknown(
              data['symptoms_json']!, _symptomsJsonMeta));
    }
    if (data.containsKey('weight_at_milestone')) {
      context.handle(
          _weightAtMilestoneMeta,
          weightAtMilestone.isAcceptableOrUnknown(
              data['weight_at_milestone']!, _weightAtMilestoneMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FollowUpMilestonesTableData map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FollowUpMilestonesTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      patientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}patient_id'])!,
      monthNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}month_number'])!,
      dueDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}due_date'])!,
      completedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}completed_at']),
      checklistJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}checklist_json'])!,
      symptomsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}symptoms_json']),
      weightAtMilestone: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}weight_at_milestone']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      syncStatus: $FollowUpMilestonesTableTable.$convertersyncStatus.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}sync_status'])!),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $FollowUpMilestonesTableTable createAlias(String alias) {
    return $FollowUpMilestonesTableTable(attachedDatabase, alias);
  }

  static TypeConverter<SyncStatus, String> $convertersyncStatus =
      const SyncStatusConverter();
}

class FollowUpMilestonesTableData extends DataClass
    implements Insertable<FollowUpMilestonesTableData> {
  final String id;
  final String patientId;
  final int monthNumber;
  final DateTime dueDate;
  final DateTime? completedAt;
  final String checklistJson;
  final String? symptomsJson;
  final double? weightAtMilestone;
  final String status;
  final SyncStatus syncStatus;
  final DateTime updatedAt;
  const FollowUpMilestonesTableData(
      {required this.id,
      required this.patientId,
      required this.monthNumber,
      required this.dueDate,
      this.completedAt,
      required this.checklistJson,
      this.symptomsJson,
      this.weightAtMilestone,
      required this.status,
      required this.syncStatus,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['month_number'] = Variable<int>(monthNumber);
    map['due_date'] = Variable<DateTime>(dueDate);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['checklist_json'] = Variable<String>(checklistJson);
    if (!nullToAbsent || symptomsJson != null) {
      map['symptoms_json'] = Variable<String>(symptomsJson);
    }
    if (!nullToAbsent || weightAtMilestone != null) {
      map['weight_at_milestone'] = Variable<double>(weightAtMilestone);
    }
    map['status'] = Variable<String>(status);
    {
      map['sync_status'] = Variable<String>(
          $FollowUpMilestonesTableTable.$convertersyncStatus.toSql(syncStatus));
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FollowUpMilestonesTableCompanion toCompanion(bool nullToAbsent) {
    return FollowUpMilestonesTableCompanion(
      id: Value(id),
      patientId: Value(patientId),
      monthNumber: Value(monthNumber),
      dueDate: Value(dueDate),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      checklistJson: Value(checklistJson),
      symptomsJson: symptomsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(symptomsJson),
      weightAtMilestone: weightAtMilestone == null && nullToAbsent
          ? const Value.absent()
          : Value(weightAtMilestone),
      status: Value(status),
      syncStatus: Value(syncStatus),
      updatedAt: Value(updatedAt),
    );
  }

  factory FollowUpMilestonesTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FollowUpMilestonesTableData(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      monthNumber: serializer.fromJson<int>(json['monthNumber']),
      dueDate: serializer.fromJson<DateTime>(json['dueDate']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      checklistJson: serializer.fromJson<String>(json['checklistJson']),
      symptomsJson: serializer.fromJson<String?>(json['symptomsJson']),
      weightAtMilestone:
          serializer.fromJson<double?>(json['weightAtMilestone']),
      status: serializer.fromJson<String>(json['status']),
      syncStatus: serializer.fromJson<SyncStatus>(json['syncStatus']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'monthNumber': serializer.toJson<int>(monthNumber),
      'dueDate': serializer.toJson<DateTime>(dueDate),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'checklistJson': serializer.toJson<String>(checklistJson),
      'symptomsJson': serializer.toJson<String?>(symptomsJson),
      'weightAtMilestone': serializer.toJson<double?>(weightAtMilestone),
      'status': serializer.toJson<String>(status),
      'syncStatus': serializer.toJson<SyncStatus>(syncStatus),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FollowUpMilestonesTableData copyWith(
          {String? id,
          String? patientId,
          int? monthNumber,
          DateTime? dueDate,
          Value<DateTime?> completedAt = const Value.absent(),
          String? checklistJson,
          Value<String?> symptomsJson = const Value.absent(),
          Value<double?> weightAtMilestone = const Value.absent(),
          String? status,
          SyncStatus? syncStatus,
          DateTime? updatedAt}) =>
      FollowUpMilestonesTableData(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        monthNumber: monthNumber ?? this.monthNumber,
        dueDate: dueDate ?? this.dueDate,
        completedAt: completedAt.present ? completedAt.value : this.completedAt,
        checklistJson: checklistJson ?? this.checklistJson,
        symptomsJson:
            symptomsJson.present ? symptomsJson.value : this.symptomsJson,
        weightAtMilestone: weightAtMilestone.present
            ? weightAtMilestone.value
            : this.weightAtMilestone,
        status: status ?? this.status,
        syncStatus: syncStatus ?? this.syncStatus,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  FollowUpMilestonesTableData copyWithCompanion(
      FollowUpMilestonesTableCompanion data) {
    return FollowUpMilestonesTableData(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      monthNumber:
          data.monthNumber.present ? data.monthNumber.value : this.monthNumber,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      completedAt:
          data.completedAt.present ? data.completedAt.value : this.completedAt,
      checklistJson: data.checklistJson.present
          ? data.checklistJson.value
          : this.checklistJson,
      symptomsJson: data.symptomsJson.present
          ? data.symptomsJson.value
          : this.symptomsJson,
      weightAtMilestone: data.weightAtMilestone.present
          ? data.weightAtMilestone.value
          : this.weightAtMilestone,
      status: data.status.present ? data.status.value : this.status,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FollowUpMilestonesTableData(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('monthNumber: $monthNumber, ')
          ..write('dueDate: $dueDate, ')
          ..write('completedAt: $completedAt, ')
          ..write('checklistJson: $checklistJson, ')
          ..write('symptomsJson: $symptomsJson, ')
          ..write('weightAtMilestone: $weightAtMilestone, ')
          ..write('status: $status, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      patientId,
      monthNumber,
      dueDate,
      completedAt,
      checklistJson,
      symptomsJson,
      weightAtMilestone,
      status,
      syncStatus,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FollowUpMilestonesTableData &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.monthNumber == this.monthNumber &&
          other.dueDate == this.dueDate &&
          other.completedAt == this.completedAt &&
          other.checklistJson == this.checklistJson &&
          other.symptomsJson == this.symptomsJson &&
          other.weightAtMilestone == this.weightAtMilestone &&
          other.status == this.status &&
          other.syncStatus == this.syncStatus &&
          other.updatedAt == this.updatedAt);
}

class FollowUpMilestonesTableCompanion
    extends UpdateCompanion<FollowUpMilestonesTableData> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<int> monthNumber;
  final Value<DateTime> dueDate;
  final Value<DateTime?> completedAt;
  final Value<String> checklistJson;
  final Value<String?> symptomsJson;
  final Value<double?> weightAtMilestone;
  final Value<String> status;
  final Value<SyncStatus> syncStatus;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FollowUpMilestonesTableCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.monthNumber = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.checklistJson = const Value.absent(),
    this.symptomsJson = const Value.absent(),
    this.weightAtMilestone = const Value.absent(),
    this.status = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FollowUpMilestonesTableCompanion.insert({
    required String id,
    required String patientId,
    required int monthNumber,
    required DateTime dueDate,
    this.completedAt = const Value.absent(),
    this.checklistJson = const Value.absent(),
    this.symptomsJson = const Value.absent(),
    this.weightAtMilestone = const Value.absent(),
    this.status = const Value.absent(),
    required SyncStatus syncStatus,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        patientId = Value(patientId),
        monthNumber = Value(monthNumber),
        dueDate = Value(dueDate),
        syncStatus = Value(syncStatus);
  static Insertable<FollowUpMilestonesTableData> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<int>? monthNumber,
    Expression<DateTime>? dueDate,
    Expression<DateTime>? completedAt,
    Expression<String>? checklistJson,
    Expression<String>? symptomsJson,
    Expression<double>? weightAtMilestone,
    Expression<String>? status,
    Expression<String>? syncStatus,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (monthNumber != null) 'month_number': monthNumber,
      if (dueDate != null) 'due_date': dueDate,
      if (completedAt != null) 'completed_at': completedAt,
      if (checklistJson != null) 'checklist_json': checklistJson,
      if (symptomsJson != null) 'symptoms_json': symptomsJson,
      if (weightAtMilestone != null) 'weight_at_milestone': weightAtMilestone,
      if (status != null) 'status': status,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FollowUpMilestonesTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? patientId,
      Value<int>? monthNumber,
      Value<DateTime>? dueDate,
      Value<DateTime?>? completedAt,
      Value<String>? checklistJson,
      Value<String?>? symptomsJson,
      Value<double?>? weightAtMilestone,
      Value<String>? status,
      Value<SyncStatus>? syncStatus,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return FollowUpMilestonesTableCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      monthNumber: monthNumber ?? this.monthNumber,
      dueDate: dueDate ?? this.dueDate,
      completedAt: completedAt ?? this.completedAt,
      checklistJson: checklistJson ?? this.checklistJson,
      symptomsJson: symptomsJson ?? this.symptomsJson,
      weightAtMilestone: weightAtMilestone ?? this.weightAtMilestone,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (monthNumber.present) {
      map['month_number'] = Variable<int>(monthNumber.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (checklistJson.present) {
      map['checklist_json'] = Variable<String>(checklistJson.value);
    }
    if (symptomsJson.present) {
      map['symptoms_json'] = Variable<String>(symptomsJson.value);
    }
    if (weightAtMilestone.present) {
      map['weight_at_milestone'] = Variable<double>(weightAtMilestone.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>($FollowUpMilestonesTableTable
          .$convertersyncStatus
          .toSql(syncStatus.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FollowUpMilestonesTableCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('monthNumber: $monthNumber, ')
          ..write('dueDate: $dueDate, ')
          ..write('completedAt: $completedAt, ')
          ..write('checklistJson: $checklistJson, ')
          ..write('symptomsJson: $symptomsJson, ')
          ..write('weightAtMilestone: $weightAtMilestone, ')
          ..write('status: $status, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhotoRegistryTableTable extends PhotoRegistryTable
    with TableInfo<$PhotoRegistryTableTable, PhotoRegistryTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotoRegistryTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patientIdMeta =
      const VerificationMeta('patientId');
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
      'patient_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES patients (id)'));
  static const VerificationMeta _imagePathEncryptedMeta =
      const VerificationMeta('imagePathEncrypted');
  @override
  late final GeneratedColumn<String> imagePathEncrypted =
      GeneratedColumn<String>('image_path_encrypted', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sha256HashMeta =
      const VerificationMeta('sha256Hash');
  @override
  late final GeneratedColumn<String> sha256Hash = GeneratedColumn<String>(
      'sha256_hash', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bodyZoneMeta =
      const VerificationMeta('bodyZone');
  @override
  late final GeneratedColumn<String> bodyZone = GeneratedColumn<String>(
      'body_zone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _capturedAtMeta =
      const VerificationMeta('capturedAt');
  @override
  late final GeneratedColumn<String> capturedAt = GeneratedColumn<String>(
      'captured_at', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<SyncStatus, String> syncStatus =
      GeneratedColumn<String>('sync_status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncStatus>(
              $PhotoRegistryTableTable.$convertersyncStatus);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        patientId,
        imagePathEncrypted,
        sha256Hash,
        bodyZone,
        capturedAt,
        notes,
        syncStatus,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photo_registry';
  @override
  VerificationContext validateIntegrity(
      Insertable<PhotoRegistryTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(_patientIdMeta,
          patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta));
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('image_path_encrypted')) {
      context.handle(
          _imagePathEncryptedMeta,
          imagePathEncrypted.isAcceptableOrUnknown(
              data['image_path_encrypted']!, _imagePathEncryptedMeta));
    } else if (isInserting) {
      context.missing(_imagePathEncryptedMeta);
    }
    if (data.containsKey('sha256_hash')) {
      context.handle(
          _sha256HashMeta,
          sha256Hash.isAcceptableOrUnknown(
              data['sha256_hash']!, _sha256HashMeta));
    } else if (isInserting) {
      context.missing(_sha256HashMeta);
    }
    if (data.containsKey('body_zone')) {
      context.handle(_bodyZoneMeta,
          bodyZone.isAcceptableOrUnknown(data['body_zone']!, _bodyZoneMeta));
    } else if (isInserting) {
      context.missing(_bodyZoneMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
          _capturedAtMeta,
          capturedAt.isAcceptableOrUnknown(
              data['captured_at']!, _capturedAtMeta));
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PhotoRegistryTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PhotoRegistryTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      patientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}patient_id'])!,
      imagePathEncrypted: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}image_path_encrypted'])!,
      sha256Hash: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sha256_hash'])!,
      bodyZone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body_zone'])!,
      capturedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}captured_at'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      syncStatus: $PhotoRegistryTableTable.$convertersyncStatus.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}sync_status'])!),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $PhotoRegistryTableTable createAlias(String alias) {
    return $PhotoRegistryTableTable(attachedDatabase, alias);
  }

  static TypeConverter<SyncStatus, String> $convertersyncStatus =
      const SyncStatusConverter();
}

class PhotoRegistryTableData extends DataClass
    implements Insertable<PhotoRegistryTableData> {
  final String id;
  final String patientId;
  final String imagePathEncrypted;
  final String sha256Hash;
  final String bodyZone;
  final String capturedAt;
  final String? notes;
  final SyncStatus syncStatus;
  final DateTime createdAt;
  const PhotoRegistryTableData(
      {required this.id,
      required this.patientId,
      required this.imagePathEncrypted,
      required this.sha256Hash,
      required this.bodyZone,
      required this.capturedAt,
      this.notes,
      required this.syncStatus,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['image_path_encrypted'] = Variable<String>(imagePathEncrypted);
    map['sha256_hash'] = Variable<String>(sha256Hash);
    map['body_zone'] = Variable<String>(bodyZone);
    map['captured_at'] = Variable<String>(capturedAt);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    {
      map['sync_status'] = Variable<String>(
          $PhotoRegistryTableTable.$convertersyncStatus.toSql(syncStatus));
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PhotoRegistryTableCompanion toCompanion(bool nullToAbsent) {
    return PhotoRegistryTableCompanion(
      id: Value(id),
      patientId: Value(patientId),
      imagePathEncrypted: Value(imagePathEncrypted),
      sha256Hash: Value(sha256Hash),
      bodyZone: Value(bodyZone),
      capturedAt: Value(capturedAt),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
    );
  }

  factory PhotoRegistryTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PhotoRegistryTableData(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      imagePathEncrypted:
          serializer.fromJson<String>(json['imagePathEncrypted']),
      sha256Hash: serializer.fromJson<String>(json['sha256Hash']),
      bodyZone: serializer.fromJson<String>(json['bodyZone']),
      capturedAt: serializer.fromJson<String>(json['capturedAt']),
      notes: serializer.fromJson<String?>(json['notes']),
      syncStatus: serializer.fromJson<SyncStatus>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'imagePathEncrypted': serializer.toJson<String>(imagePathEncrypted),
      'sha256Hash': serializer.toJson<String>(sha256Hash),
      'bodyZone': serializer.toJson<String>(bodyZone),
      'capturedAt': serializer.toJson<String>(capturedAt),
      'notes': serializer.toJson<String?>(notes),
      'syncStatus': serializer.toJson<SyncStatus>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PhotoRegistryTableData copyWith(
          {String? id,
          String? patientId,
          String? imagePathEncrypted,
          String? sha256Hash,
          String? bodyZone,
          String? capturedAt,
          Value<String?> notes = const Value.absent(),
          SyncStatus? syncStatus,
          DateTime? createdAt}) =>
      PhotoRegistryTableData(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        imagePathEncrypted: imagePathEncrypted ?? this.imagePathEncrypted,
        sha256Hash: sha256Hash ?? this.sha256Hash,
        bodyZone: bodyZone ?? this.bodyZone,
        capturedAt: capturedAt ?? this.capturedAt,
        notes: notes.present ? notes.value : this.notes,
        syncStatus: syncStatus ?? this.syncStatus,
        createdAt: createdAt ?? this.createdAt,
      );
  PhotoRegistryTableData copyWithCompanion(PhotoRegistryTableCompanion data) {
    return PhotoRegistryTableData(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      imagePathEncrypted: data.imagePathEncrypted.present
          ? data.imagePathEncrypted.value
          : this.imagePathEncrypted,
      sha256Hash:
          data.sha256Hash.present ? data.sha256Hash.value : this.sha256Hash,
      bodyZone: data.bodyZone.present ? data.bodyZone.value : this.bodyZone,
      capturedAt:
          data.capturedAt.present ? data.capturedAt.value : this.capturedAt,
      notes: data.notes.present ? data.notes.value : this.notes,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PhotoRegistryTableData(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('imagePathEncrypted: $imagePathEncrypted, ')
          ..write('sha256Hash: $sha256Hash, ')
          ..write('bodyZone: $bodyZone, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('notes: $notes, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, patientId, imagePathEncrypted, sha256Hash,
      bodyZone, capturedAt, notes, syncStatus, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PhotoRegistryTableData &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.imagePathEncrypted == this.imagePathEncrypted &&
          other.sha256Hash == this.sha256Hash &&
          other.bodyZone == this.bodyZone &&
          other.capturedAt == this.capturedAt &&
          other.notes == this.notes &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt);
}

class PhotoRegistryTableCompanion
    extends UpdateCompanion<PhotoRegistryTableData> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<String> imagePathEncrypted;
  final Value<String> sha256Hash;
  final Value<String> bodyZone;
  final Value<String> capturedAt;
  final Value<String?> notes;
  final Value<SyncStatus> syncStatus;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PhotoRegistryTableCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.imagePathEncrypted = const Value.absent(),
    this.sha256Hash = const Value.absent(),
    this.bodyZone = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.notes = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhotoRegistryTableCompanion.insert({
    required String id,
    required String patientId,
    required String imagePathEncrypted,
    required String sha256Hash,
    required String bodyZone,
    required String capturedAt,
    this.notes = const Value.absent(),
    required SyncStatus syncStatus,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        patientId = Value(patientId),
        imagePathEncrypted = Value(imagePathEncrypted),
        sha256Hash = Value(sha256Hash),
        bodyZone = Value(bodyZone),
        capturedAt = Value(capturedAt),
        syncStatus = Value(syncStatus);
  static Insertable<PhotoRegistryTableData> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<String>? imagePathEncrypted,
    Expression<String>? sha256Hash,
    Expression<String>? bodyZone,
    Expression<String>? capturedAt,
    Expression<String>? notes,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (imagePathEncrypted != null)
        'image_path_encrypted': imagePathEncrypted,
      if (sha256Hash != null) 'sha256_hash': sha256Hash,
      if (bodyZone != null) 'body_zone': bodyZone,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (notes != null) 'notes': notes,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhotoRegistryTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? patientId,
      Value<String>? imagePathEncrypted,
      Value<String>? sha256Hash,
      Value<String>? bodyZone,
      Value<String>? capturedAt,
      Value<String?>? notes,
      Value<SyncStatus>? syncStatus,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return PhotoRegistryTableCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      imagePathEncrypted: imagePathEncrypted ?? this.imagePathEncrypted,
      sha256Hash: sha256Hash ?? this.sha256Hash,
      bodyZone: bodyZone ?? this.bodyZone,
      capturedAt: capturedAt ?? this.capturedAt,
      notes: notes ?? this.notes,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (imagePathEncrypted.present) {
      map['image_path_encrypted'] = Variable<String>(imagePathEncrypted.value);
    }
    if (sha256Hash.present) {
      map['sha256_hash'] = Variable<String>(sha256Hash.value);
    }
    if (bodyZone.present) {
      map['body_zone'] = Variable<String>(bodyZone.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<String>(capturedAt.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>($PhotoRegistryTableTable
          .$convertersyncStatus
          .toSql(syncStatus.value));
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhotoRegistryTableCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('imagePathEncrypted: $imagePathEncrypted, ')
          ..write('sha256Hash: $sha256Hash, ')
          ..write('bodyZone: $bodyZone, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('notes: $notes, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncQueueTableTable extends SyncQueueTable
    with TableInfo<$SyncQueueTableTable, SyncQueueTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncQueueTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entityTypeMeta =
      const VerificationMeta('entityType');
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
      'entity_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityIdMeta =
      const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
      'entity_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<SyncOperation, String> operation =
      GeneratedColumn<String>('operation', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncOperation>(
              $SyncQueueTableTable.$converteroperation);
  static const VerificationMeta _payloadJsonMeta =
      const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
      'payload_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _retryCountMeta =
      const VerificationMeta('retryCount');
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
      'retry_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _nextRetryAtMeta =
      const VerificationMeta('nextRetryAt');
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
      'next_retry_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  late final GeneratedColumnWithTypeConverter<SyncStatus, String> status =
      GeneratedColumn<String>('status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncStatus>($SyncQueueTableTable.$converterstatus);
  static const VerificationMeta _errorMessageMeta =
      const VerificationMeta('errorMessage');
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
      'error_message', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _processedAtMeta =
      const VerificationMeta('processedAt');
  @override
  late final GeneratedColumn<DateTime> processedAt = GeneratedColumn<DateTime>(
      'processed_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        entityType,
        entityId,
        operation,
        payloadJson,
        retryCount,
        nextRetryAt,
        status,
        errorMessage,
        createdAt,
        processedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_queue';
  @override
  VerificationContext validateIntegrity(Insertable<SyncQueueTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entity_type')) {
      context.handle(
          _entityTypeMeta,
          entityType.isAcceptableOrUnknown(
              data['entity_type']!, _entityTypeMeta));
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta,
          entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
          _payloadJsonMeta,
          payloadJson.isAcceptableOrUnknown(
              data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
          _retryCountMeta,
          retryCount.isAcceptableOrUnknown(
              data['retry_count']!, _retryCountMeta));
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
          _nextRetryAtMeta,
          nextRetryAt.isAcceptableOrUnknown(
              data['next_retry_at']!, _nextRetryAtMeta));
    }
    if (data.containsKey('error_message')) {
      context.handle(
          _errorMessageMeta,
          errorMessage.isAcceptableOrUnknown(
              data['error_message']!, _errorMessageMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('processed_at')) {
      context.handle(
          _processedAtMeta,
          processedAt.isAcceptableOrUnknown(
              data['processed_at']!, _processedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncQueueTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncQueueTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entityType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_type'])!,
      entityId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_id'])!,
      operation: $SyncQueueTableTable.$converteroperation.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.string, data['${effectivePrefix}operation'])!),
      payloadJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      retryCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}retry_count'])!,
      nextRetryAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}next_retry_at'])!,
      status: $SyncQueueTableTable.$converterstatus.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!),
      errorMessage: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}error_message']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      processedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}processed_at']),
    );
  }

  @override
  $SyncQueueTableTable createAlias(String alias) {
    return $SyncQueueTableTable(attachedDatabase, alias);
  }

  static TypeConverter<SyncOperation, String> $converteroperation =
      const SyncOperationConverter();
  static TypeConverter<SyncStatus, String> $converterstatus =
      const SyncStatusConverter();
}

class SyncQueueTableData extends DataClass
    implements Insertable<SyncQueueTableData> {
  final int id;
  final String entityType;
  final String entityId;
  final SyncOperation operation;
  final String payloadJson;
  final int retryCount;
  final DateTime nextRetryAt;
  final SyncStatus status;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? processedAt;
  const SyncQueueTableData(
      {required this.id,
      required this.entityType,
      required this.entityId,
      required this.operation,
      required this.payloadJson,
      required this.retryCount,
      required this.nextRetryAt,
      required this.status,
      this.errorMessage,
      required this.createdAt,
      this.processedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    {
      map['operation'] = Variable<String>(
          $SyncQueueTableTable.$converteroperation.toSql(operation));
    }
    map['payload_json'] = Variable<String>(payloadJson);
    map['retry_count'] = Variable<int>(retryCount);
    map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    {
      map['status'] =
          Variable<String>($SyncQueueTableTable.$converterstatus.toSql(status));
    }
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || processedAt != null) {
      map['processed_at'] = Variable<DateTime>(processedAt);
    }
    return map;
  }

  SyncQueueTableCompanion toCompanion(bool nullToAbsent) {
    return SyncQueueTableCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      operation: Value(operation),
      payloadJson: Value(payloadJson),
      retryCount: Value(retryCount),
      nextRetryAt: Value(nextRetryAt),
      status: Value(status),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      createdAt: Value(createdAt),
      processedAt: processedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(processedAt),
    );
  }

  factory SyncQueueTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncQueueTableData(
      id: serializer.fromJson<int>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      operation: serializer.fromJson<SyncOperation>(json['operation']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      nextRetryAt: serializer.fromJson<DateTime>(json['nextRetryAt']),
      status: serializer.fromJson<SyncStatus>(json['status']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      processedAt: serializer.fromJson<DateTime?>(json['processedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'operation': serializer.toJson<SyncOperation>(operation),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'retryCount': serializer.toJson<int>(retryCount),
      'nextRetryAt': serializer.toJson<DateTime>(nextRetryAt),
      'status': serializer.toJson<SyncStatus>(status),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'processedAt': serializer.toJson<DateTime?>(processedAt),
    };
  }

  SyncQueueTableData copyWith(
          {int? id,
          String? entityType,
          String? entityId,
          SyncOperation? operation,
          String? payloadJson,
          int? retryCount,
          DateTime? nextRetryAt,
          SyncStatus? status,
          Value<String?> errorMessage = const Value.absent(),
          DateTime? createdAt,
          Value<DateTime?> processedAt = const Value.absent()}) =>
      SyncQueueTableData(
        id: id ?? this.id,
        entityType: entityType ?? this.entityType,
        entityId: entityId ?? this.entityId,
        operation: operation ?? this.operation,
        payloadJson: payloadJson ?? this.payloadJson,
        retryCount: retryCount ?? this.retryCount,
        nextRetryAt: nextRetryAt ?? this.nextRetryAt,
        status: status ?? this.status,
        errorMessage:
            errorMessage.present ? errorMessage.value : this.errorMessage,
        createdAt: createdAt ?? this.createdAt,
        processedAt: processedAt.present ? processedAt.value : this.processedAt,
      );
  SyncQueueTableData copyWithCompanion(SyncQueueTableCompanion data) {
    return SyncQueueTableData(
      id: data.id.present ? data.id.value : this.id,
      entityType:
          data.entityType.present ? data.entityType.value : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      operation: data.operation.present ? data.operation.value : this.operation,
      payloadJson:
          data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      retryCount:
          data.retryCount.present ? data.retryCount.value : this.retryCount,
      nextRetryAt:
          data.nextRetryAt.present ? data.nextRetryAt.value : this.nextRetryAt,
      status: data.status.present ? data.status.value : this.status,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      processedAt:
          data.processedAt.present ? data.processedAt.value : this.processedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueTableData(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('status: $status, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('processedAt: $processedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      entityType,
      entityId,
      operation,
      payloadJson,
      retryCount,
      nextRetryAt,
      status,
      errorMessage,
      createdAt,
      processedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncQueueTableData &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.operation == this.operation &&
          other.payloadJson == this.payloadJson &&
          other.retryCount == this.retryCount &&
          other.nextRetryAt == this.nextRetryAt &&
          other.status == this.status &&
          other.errorMessage == this.errorMessage &&
          other.createdAt == this.createdAt &&
          other.processedAt == this.processedAt);
}

class SyncQueueTableCompanion extends UpdateCompanion<SyncQueueTableData> {
  final Value<int> id;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<SyncOperation> operation;
  final Value<String> payloadJson;
  final Value<int> retryCount;
  final Value<DateTime> nextRetryAt;
  final Value<SyncStatus> status;
  final Value<String?> errorMessage;
  final Value<DateTime> createdAt;
  final Value<DateTime?> processedAt;
  const SyncQueueTableCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.operation = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.status = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.processedAt = const Value.absent(),
  });
  SyncQueueTableCompanion.insert({
    this.id = const Value.absent(),
    required String entityType,
    required String entityId,
    required SyncOperation operation,
    required String payloadJson,
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    required SyncStatus status,
    this.errorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.processedAt = const Value.absent(),
  })  : entityType = Value(entityType),
        entityId = Value(entityId),
        operation = Value(operation),
        payloadJson = Value(payloadJson),
        status = Value(status);
  static Insertable<SyncQueueTableData> custom({
    Expression<int>? id,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? operation,
    Expression<String>? payloadJson,
    Expression<int>? retryCount,
    Expression<DateTime>? nextRetryAt,
    Expression<String>? status,
    Expression<String>? errorMessage,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? processedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (operation != null) 'operation': operation,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (status != null) 'status': status,
      if (errorMessage != null) 'error_message': errorMessage,
      if (createdAt != null) 'created_at': createdAt,
      if (processedAt != null) 'processed_at': processedAt,
    });
  }

  SyncQueueTableCompanion copyWith(
      {Value<int>? id,
      Value<String>? entityType,
      Value<String>? entityId,
      Value<SyncOperation>? operation,
      Value<String>? payloadJson,
      Value<int>? retryCount,
      Value<DateTime>? nextRetryAt,
      Value<SyncStatus>? status,
      Value<String?>? errorMessage,
      Value<DateTime>? createdAt,
      Value<DateTime?>? processedAt}) {
    return SyncQueueTableCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payloadJson: payloadJson ?? this.payloadJson,
      retryCount: retryCount ?? this.retryCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
      processedAt: processedAt ?? this.processedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(
          $SyncQueueTableTable.$converteroperation.toSql(operation.value));
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
          $SyncQueueTableTable.$converterstatus.toSql(status.value));
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (processedAt.present) {
      map['processed_at'] = Variable<DateTime>(processedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueTableCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('status: $status, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('processedAt: $processedAt')
          ..write(')'))
        .toString();
  }
}

class $PhotosTableTable extends PhotosTable
    with TableInfo<$PhotosTableTable, PhotosTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotosTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patientIdMeta =
      const VerificationMeta('patientId');
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
      'patient_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES patients (id)'));
  static const VerificationMeta _photoTypeMeta =
      const VerificationMeta('photoType');
  @override
  late final GeneratedColumn<String> photoType = GeneratedColumn<String>(
      'photo_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _localPathMeta =
      const VerificationMeta('localPath');
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
      'local_path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sha256HashMeta =
      const VerificationMeta('sha256Hash');
  @override
  late final GeneratedColumn<String> sha256Hash = GeneratedColumn<String>(
      'sha256_hash', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _takenAtMeta =
      const VerificationMeta('takenAt');
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
      'taken_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _weightAtTimeMeta =
      const VerificationMeta('weightAtTime');
  @override
  late final GeneratedColumn<double> weightAtTime = GeneratedColumn<double>(
      'weight_at_time', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _lifecycleStageMeta =
      const VerificationMeta('lifecycleStage');
  @override
  late final GeneratedColumn<String> lifecycleStage = GeneratedColumn<String>(
      'lifecycle_stage', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<SyncStatus, String> syncStatus =
      GeneratedColumn<String>('sync_status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncStatus>($PhotosTableTable.$convertersyncStatus);
  static const VerificationMeta _syncedAtMeta =
      const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
      'synced_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        patientId,
        photoType,
        localPath,
        sha256Hash,
        takenAt,
        weightAtTime,
        lifecycleStage,
        syncStatus,
        syncedAt,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photos';
  @override
  VerificationContext validateIntegrity(Insertable<PhotosTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(_patientIdMeta,
          patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta));
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('photo_type')) {
      context.handle(_photoTypeMeta,
          photoType.isAcceptableOrUnknown(data['photo_type']!, _photoTypeMeta));
    } else if (isInserting) {
      context.missing(_photoTypeMeta);
    }
    if (data.containsKey('local_path')) {
      context.handle(_localPathMeta,
          localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta));
    } else if (isInserting) {
      context.missing(_localPathMeta);
    }
    if (data.containsKey('sha256_hash')) {
      context.handle(
          _sha256HashMeta,
          sha256Hash.isAcceptableOrUnknown(
              data['sha256_hash']!, _sha256HashMeta));
    } else if (isInserting) {
      context.missing(_sha256HashMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(_takenAtMeta,
          takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta));
    }
    if (data.containsKey('weight_at_time')) {
      context.handle(
          _weightAtTimeMeta,
          weightAtTime.isAcceptableOrUnknown(
              data['weight_at_time']!, _weightAtTimeMeta));
    }
    if (data.containsKey('lifecycle_stage')) {
      context.handle(
          _lifecycleStageMeta,
          lifecycleStage.isAcceptableOrUnknown(
              data['lifecycle_stage']!, _lifecycleStageMeta));
    } else if (isInserting) {
      context.missing(_lifecycleStageMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(_syncedAtMeta,
          syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PhotosTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PhotosTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      patientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}patient_id'])!,
      photoType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_type'])!,
      localPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}local_path'])!,
      sha256Hash: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sha256_hash'])!,
      takenAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}taken_at'])!,
      weightAtTime: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}weight_at_time']),
      lifecycleStage: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}lifecycle_stage'])!,
      syncStatus: $PhotosTableTable.$convertersyncStatus.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}sync_status'])!),
      syncedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}synced_at']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $PhotosTableTable createAlias(String alias) {
    return $PhotosTableTable(attachedDatabase, alias);
  }

  static TypeConverter<SyncStatus, String> $convertersyncStatus =
      const SyncStatusConverter();
}

class PhotosTableData extends DataClass implements Insertable<PhotosTableData> {
  final String id;
  final String patientId;

  /// PhotoType enum value: front | side | back
  final String photoType;

  /// Absolute path to the AES-256 encrypted image file on device.
  final String localPath;

  /// SHA-256 hash of the original (unencrypted) image bytes.
  final String sha256Hash;
  final DateTime takenAt;

  /// Patient weight in kg at the time the photo was taken.
  final double? weightAtTime;

  /// LifecycleStage label: preOperative | oneMonth | threeMonths | etc.
  final String lifecycleStage;
  final SyncStatus syncStatus;
  final DateTime? syncedAt;
  final DateTime createdAt;
  const PhotosTableData(
      {required this.id,
      required this.patientId,
      required this.photoType,
      required this.localPath,
      required this.sha256Hash,
      required this.takenAt,
      this.weightAtTime,
      required this.lifecycleStage,
      required this.syncStatus,
      this.syncedAt,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['photo_type'] = Variable<String>(photoType);
    map['local_path'] = Variable<String>(localPath);
    map['sha256_hash'] = Variable<String>(sha256Hash);
    map['taken_at'] = Variable<DateTime>(takenAt);
    if (!nullToAbsent || weightAtTime != null) {
      map['weight_at_time'] = Variable<double>(weightAtTime);
    }
    map['lifecycle_stage'] = Variable<String>(lifecycleStage);
    {
      map['sync_status'] = Variable<String>(
          $PhotosTableTable.$convertersyncStatus.toSql(syncStatus));
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PhotosTableCompanion toCompanion(bool nullToAbsent) {
    return PhotosTableCompanion(
      id: Value(id),
      patientId: Value(patientId),
      photoType: Value(photoType),
      localPath: Value(localPath),
      sha256Hash: Value(sha256Hash),
      takenAt: Value(takenAt),
      weightAtTime: weightAtTime == null && nullToAbsent
          ? const Value.absent()
          : Value(weightAtTime),
      lifecycleStage: Value(lifecycleStage),
      syncStatus: Value(syncStatus),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      createdAt: Value(createdAt),
    );
  }

  factory PhotosTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PhotosTableData(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      photoType: serializer.fromJson<String>(json['photoType']),
      localPath: serializer.fromJson<String>(json['localPath']),
      sha256Hash: serializer.fromJson<String>(json['sha256Hash']),
      takenAt: serializer.fromJson<DateTime>(json['takenAt']),
      weightAtTime: serializer.fromJson<double?>(json['weightAtTime']),
      lifecycleStage: serializer.fromJson<String>(json['lifecycleStage']),
      syncStatus: serializer.fromJson<SyncStatus>(json['syncStatus']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'photoType': serializer.toJson<String>(photoType),
      'localPath': serializer.toJson<String>(localPath),
      'sha256Hash': serializer.toJson<String>(sha256Hash),
      'takenAt': serializer.toJson<DateTime>(takenAt),
      'weightAtTime': serializer.toJson<double?>(weightAtTime),
      'lifecycleStage': serializer.toJson<String>(lifecycleStage),
      'syncStatus': serializer.toJson<SyncStatus>(syncStatus),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PhotosTableData copyWith(
          {String? id,
          String? patientId,
          String? photoType,
          String? localPath,
          String? sha256Hash,
          DateTime? takenAt,
          Value<double?> weightAtTime = const Value.absent(),
          String? lifecycleStage,
          SyncStatus? syncStatus,
          Value<DateTime?> syncedAt = const Value.absent(),
          DateTime? createdAt}) =>
      PhotosTableData(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        photoType: photoType ?? this.photoType,
        localPath: localPath ?? this.localPath,
        sha256Hash: sha256Hash ?? this.sha256Hash,
        takenAt: takenAt ?? this.takenAt,
        weightAtTime:
            weightAtTime.present ? weightAtTime.value : this.weightAtTime,
        lifecycleStage: lifecycleStage ?? this.lifecycleStage,
        syncStatus: syncStatus ?? this.syncStatus,
        syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
        createdAt: createdAt ?? this.createdAt,
      );
  PhotosTableData copyWithCompanion(PhotosTableCompanion data) {
    return PhotosTableData(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      photoType: data.photoType.present ? data.photoType.value : this.photoType,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      sha256Hash:
          data.sha256Hash.present ? data.sha256Hash.value : this.sha256Hash,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      weightAtTime: data.weightAtTime.present
          ? data.weightAtTime.value
          : this.weightAtTime,
      lifecycleStage: data.lifecycleStage.present
          ? data.lifecycleStage.value
          : this.lifecycleStage,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PhotosTableData(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('photoType: $photoType, ')
          ..write('localPath: $localPath, ')
          ..write('sha256Hash: $sha256Hash, ')
          ..write('takenAt: $takenAt, ')
          ..write('weightAtTime: $weightAtTime, ')
          ..write('lifecycleStage: $lifecycleStage, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      patientId,
      photoType,
      localPath,
      sha256Hash,
      takenAt,
      weightAtTime,
      lifecycleStage,
      syncStatus,
      syncedAt,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PhotosTableData &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.photoType == this.photoType &&
          other.localPath == this.localPath &&
          other.sha256Hash == this.sha256Hash &&
          other.takenAt == this.takenAt &&
          other.weightAtTime == this.weightAtTime &&
          other.lifecycleStage == this.lifecycleStage &&
          other.syncStatus == this.syncStatus &&
          other.syncedAt == this.syncedAt &&
          other.createdAt == this.createdAt);
}

class PhotosTableCompanion extends UpdateCompanion<PhotosTableData> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<String> photoType;
  final Value<String> localPath;
  final Value<String> sha256Hash;
  final Value<DateTime> takenAt;
  final Value<double?> weightAtTime;
  final Value<String> lifecycleStage;
  final Value<SyncStatus> syncStatus;
  final Value<DateTime?> syncedAt;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PhotosTableCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.photoType = const Value.absent(),
    this.localPath = const Value.absent(),
    this.sha256Hash = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.weightAtTime = const Value.absent(),
    this.lifecycleStage = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhotosTableCompanion.insert({
    required String id,
    required String patientId,
    required String photoType,
    required String localPath,
    required String sha256Hash,
    this.takenAt = const Value.absent(),
    this.weightAtTime = const Value.absent(),
    required String lifecycleStage,
    required SyncStatus syncStatus,
    this.syncedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        patientId = Value(patientId),
        photoType = Value(photoType),
        localPath = Value(localPath),
        sha256Hash = Value(sha256Hash),
        lifecycleStage = Value(lifecycleStage),
        syncStatus = Value(syncStatus);
  static Insertable<PhotosTableData> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<String>? photoType,
    Expression<String>? localPath,
    Expression<String>? sha256Hash,
    Expression<DateTime>? takenAt,
    Expression<double>? weightAtTime,
    Expression<String>? lifecycleStage,
    Expression<String>? syncStatus,
    Expression<DateTime>? syncedAt,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (photoType != null) 'photo_type': photoType,
      if (localPath != null) 'local_path': localPath,
      if (sha256Hash != null) 'sha256_hash': sha256Hash,
      if (takenAt != null) 'taken_at': takenAt,
      if (weightAtTime != null) 'weight_at_time': weightAtTime,
      if (lifecycleStage != null) 'lifecycle_stage': lifecycleStage,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhotosTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? patientId,
      Value<String>? photoType,
      Value<String>? localPath,
      Value<String>? sha256Hash,
      Value<DateTime>? takenAt,
      Value<double?>? weightAtTime,
      Value<String>? lifecycleStage,
      Value<SyncStatus>? syncStatus,
      Value<DateTime?>? syncedAt,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return PhotosTableCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      photoType: photoType ?? this.photoType,
      localPath: localPath ?? this.localPath,
      sha256Hash: sha256Hash ?? this.sha256Hash,
      takenAt: takenAt ?? this.takenAt,
      weightAtTime: weightAtTime ?? this.weightAtTime,
      lifecycleStage: lifecycleStage ?? this.lifecycleStage,
      syncStatus: syncStatus ?? this.syncStatus,
      syncedAt: syncedAt ?? this.syncedAt,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (photoType.present) {
      map['photo_type'] = Variable<String>(photoType.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (sha256Hash.present) {
      map['sha256_hash'] = Variable<String>(sha256Hash.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    if (weightAtTime.present) {
      map['weight_at_time'] = Variable<double>(weightAtTime.value);
    }
    if (lifecycleStage.present) {
      map['lifecycle_stage'] = Variable<String>(lifecycleStage.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(
          $PhotosTableTable.$convertersyncStatus.toSql(syncStatus.value));
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhotosTableCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('photoType: $photoType, ')
          ..write('localPath: $localPath, ')
          ..write('sha256Hash: $sha256Hash, ')
          ..write('takenAt: $takenAt, ')
          ..write('weightAtTime: $weightAtTime, ')
          ..write('lifecycleStage: $lifecycleStage, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GamificationEventsTableTable extends GamificationEventsTable
    with TableInfo<$GamificationEventsTableTable, GamificationEventsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GamificationEventsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patientIdMeta =
      const VerificationMeta('patientId');
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
      'patient_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES patients (id)'));
  static const VerificationMeta _eventTypeMeta =
      const VerificationMeta('eventType');
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
      'event_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _pointsEarnedMeta =
      const VerificationMeta('pointsEarned');
  @override
  late final GeneratedColumn<int> pointsEarned = GeneratedColumn<int>(
      'points_earned', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  late final GeneratedColumnWithTypeConverter<SyncStatus, String> syncStatus =
      GeneratedColumn<String>('sync_status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SyncStatus>(
              $GamificationEventsTableTable.$convertersyncStatus);
  @override
  List<GeneratedColumn> get $columns =>
      [id, patientId, eventType, pointsEarned, createdAt, syncStatus];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gamification_events';
  @override
  VerificationContext validateIntegrity(
      Insertable<GamificationEventsTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(_patientIdMeta,
          patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta));
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('event_type')) {
      context.handle(_eventTypeMeta,
          eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta));
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('points_earned')) {
      context.handle(
          _pointsEarnedMeta,
          pointsEarned.isAcceptableOrUnknown(
              data['points_earned']!, _pointsEarnedMeta));
    } else if (isInserting) {
      context.missing(_pointsEarnedMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GamificationEventsTableData map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GamificationEventsTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      patientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}patient_id'])!,
      eventType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}event_type'])!,
      pointsEarned: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}points_earned'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      syncStatus: $GamificationEventsTableTable.$convertersyncStatus.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}sync_status'])!),
    );
  }

  @override
  $GamificationEventsTableTable createAlias(String alias) {
    return $GamificationEventsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<SyncStatus, String> $convertersyncStatus =
      const SyncStatusConverter();
}

class GamificationEventsTableData extends DataClass
    implements Insertable<GamificationEventsTableData> {
  final String id;
  final String patientId;

  /// GamificationEventType enum value:
  /// checkIn | photoSubmission | milestoneCompleted | streakBonus |
  /// appointmentAttended | profileCompleted
  final String eventType;
  final int pointsEarned;
  final DateTime createdAt;

  /// pending | synced | dead_letter
  final SyncStatus syncStatus;
  const GamificationEventsTableData(
      {required this.id,
      required this.patientId,
      required this.eventType,
      required this.pointsEarned,
      required this.createdAt,
      required this.syncStatus});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['event_type'] = Variable<String>(eventType);
    map['points_earned'] = Variable<int>(pointsEarned);
    map['created_at'] = Variable<DateTime>(createdAt);
    {
      map['sync_status'] = Variable<String>(
          $GamificationEventsTableTable.$convertersyncStatus.toSql(syncStatus));
    }
    return map;
  }

  GamificationEventsTableCompanion toCompanion(bool nullToAbsent) {
    return GamificationEventsTableCompanion(
      id: Value(id),
      patientId: Value(patientId),
      eventType: Value(eventType),
      pointsEarned: Value(pointsEarned),
      createdAt: Value(createdAt),
      syncStatus: Value(syncStatus),
    );
  }

  factory GamificationEventsTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GamificationEventsTableData(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      eventType: serializer.fromJson<String>(json['eventType']),
      pointsEarned: serializer.fromJson<int>(json['pointsEarned']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      syncStatus: serializer.fromJson<SyncStatus>(json['syncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'eventType': serializer.toJson<String>(eventType),
      'pointsEarned': serializer.toJson<int>(pointsEarned),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'syncStatus': serializer.toJson<SyncStatus>(syncStatus),
    };
  }

  GamificationEventsTableData copyWith(
          {String? id,
          String? patientId,
          String? eventType,
          int? pointsEarned,
          DateTime? createdAt,
          SyncStatus? syncStatus}) =>
      GamificationEventsTableData(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        eventType: eventType ?? this.eventType,
        pointsEarned: pointsEarned ?? this.pointsEarned,
        createdAt: createdAt ?? this.createdAt,
        syncStatus: syncStatus ?? this.syncStatus,
      );
  GamificationEventsTableData copyWithCompanion(
      GamificationEventsTableCompanion data) {
    return GamificationEventsTableData(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      pointsEarned: data.pointsEarned.present
          ? data.pointsEarned.value
          : this.pointsEarned,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GamificationEventsTableData(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('eventType: $eventType, ')
          ..write('pointsEarned: $pointsEarned, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, patientId, eventType, pointsEarned, createdAt, syncStatus);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GamificationEventsTableData &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.eventType == this.eventType &&
          other.pointsEarned == this.pointsEarned &&
          other.createdAt == this.createdAt &&
          other.syncStatus == this.syncStatus);
}

class GamificationEventsTableCompanion
    extends UpdateCompanion<GamificationEventsTableData> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<String> eventType;
  final Value<int> pointsEarned;
  final Value<DateTime> createdAt;
  final Value<SyncStatus> syncStatus;
  final Value<int> rowid;
  const GamificationEventsTableCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.eventType = const Value.absent(),
    this.pointsEarned = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GamificationEventsTableCompanion.insert({
    required String id,
    required String patientId,
    required String eventType,
    required int pointsEarned,
    this.createdAt = const Value.absent(),
    required SyncStatus syncStatus,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        patientId = Value(patientId),
        eventType = Value(eventType),
        pointsEarned = Value(pointsEarned),
        syncStatus = Value(syncStatus);
  static Insertable<GamificationEventsTableData> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<String>? eventType,
    Expression<int>? pointsEarned,
    Expression<DateTime>? createdAt,
    Expression<String>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (eventType != null) 'event_type': eventType,
      if (pointsEarned != null) 'points_earned': pointsEarned,
      if (createdAt != null) 'created_at': createdAt,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GamificationEventsTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? patientId,
      Value<String>? eventType,
      Value<int>? pointsEarned,
      Value<DateTime>? createdAt,
      Value<SyncStatus>? syncStatus,
      Value<int>? rowid}) {
    return GamificationEventsTableCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      eventType: eventType ?? this.eventType,
      pointsEarned: pointsEarned ?? this.pointsEarned,
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (pointsEarned.present) {
      map['points_earned'] = Variable<int>(pointsEarned.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>($GamificationEventsTableTable
          .$convertersyncStatus
          .toSql(syncStatus.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GamificationEventsTableCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('eventType: $eventType, ')
          ..write('pointsEarned: $pointsEarned, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GamificationBadgesTableTable extends GamificationBadgesTable
    with TableInfo<$GamificationBadgesTableTable, GamificationBadgesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GamificationBadgesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patientIdMeta =
      const VerificationMeta('patientId');
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
      'patient_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES patients (id)'));
  static const VerificationMeta _badgeIdMeta =
      const VerificationMeta('badgeId');
  @override
  late final GeneratedColumn<String> badgeId = GeneratedColumn<String>(
      'badge_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isEarnedMeta =
      const VerificationMeta('isEarned');
  @override
  late final GeneratedColumn<bool> isEarned = GeneratedColumn<bool>(
      'is_earned', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_earned" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _earnedAtMeta =
      const VerificationMeta('earnedAt');
  @override
  late final GeneratedColumn<DateTime> earnedAt = GeneratedColumn<DateTime>(
      'earned_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, patientId, badgeId, isEarned, earnedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gamification_badges';
  @override
  VerificationContext validateIntegrity(
      Insertable<GamificationBadgesTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(_patientIdMeta,
          patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta));
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('badge_id')) {
      context.handle(_badgeIdMeta,
          badgeId.isAcceptableOrUnknown(data['badge_id']!, _badgeIdMeta));
    } else if (isInserting) {
      context.missing(_badgeIdMeta);
    }
    if (data.containsKey('is_earned')) {
      context.handle(_isEarnedMeta,
          isEarned.isAcceptableOrUnknown(data['is_earned']!, _isEarnedMeta));
    }
    if (data.containsKey('earned_at')) {
      context.handle(_earnedAtMeta,
          earnedAt.isAcceptableOrUnknown(data['earned_at']!, _earnedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GamificationBadgesTableData map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GamificationBadgesTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      patientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}patient_id'])!,
      badgeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}badge_id'])!,
      isEarned: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_earned'])!,
      earnedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}earned_at']),
    );
  }

  @override
  $GamificationBadgesTableTable createAlias(String alias) {
    return $GamificationBadgesTableTable(attachedDatabase, alias);
  }
}

class GamificationBadgesTableData extends DataClass
    implements Insertable<GamificationBadgesTableData> {
  final String id;
  final String patientId;

  /// Badge ID matching BadgeEntity.id constants (e.g. 'first_step').
  final String badgeId;
  final bool isEarned;
  final DateTime? earnedAt;
  const GamificationBadgesTableData(
      {required this.id,
      required this.patientId,
      required this.badgeId,
      required this.isEarned,
      this.earnedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['badge_id'] = Variable<String>(badgeId);
    map['is_earned'] = Variable<bool>(isEarned);
    if (!nullToAbsent || earnedAt != null) {
      map['earned_at'] = Variable<DateTime>(earnedAt);
    }
    return map;
  }

  GamificationBadgesTableCompanion toCompanion(bool nullToAbsent) {
    return GamificationBadgesTableCompanion(
      id: Value(id),
      patientId: Value(patientId),
      badgeId: Value(badgeId),
      isEarned: Value(isEarned),
      earnedAt: earnedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(earnedAt),
    );
  }

  factory GamificationBadgesTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GamificationBadgesTableData(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      badgeId: serializer.fromJson<String>(json['badgeId']),
      isEarned: serializer.fromJson<bool>(json['isEarned']),
      earnedAt: serializer.fromJson<DateTime?>(json['earnedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'badgeId': serializer.toJson<String>(badgeId),
      'isEarned': serializer.toJson<bool>(isEarned),
      'earnedAt': serializer.toJson<DateTime?>(earnedAt),
    };
  }

  GamificationBadgesTableData copyWith(
          {String? id,
          String? patientId,
          String? badgeId,
          bool? isEarned,
          Value<DateTime?> earnedAt = const Value.absent()}) =>
      GamificationBadgesTableData(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        badgeId: badgeId ?? this.badgeId,
        isEarned: isEarned ?? this.isEarned,
        earnedAt: earnedAt.present ? earnedAt.value : this.earnedAt,
      );
  GamificationBadgesTableData copyWithCompanion(
      GamificationBadgesTableCompanion data) {
    return GamificationBadgesTableData(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      badgeId: data.badgeId.present ? data.badgeId.value : this.badgeId,
      isEarned: data.isEarned.present ? data.isEarned.value : this.isEarned,
      earnedAt: data.earnedAt.present ? data.earnedAt.value : this.earnedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GamificationBadgesTableData(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('badgeId: $badgeId, ')
          ..write('isEarned: $isEarned, ')
          ..write('earnedAt: $earnedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, patientId, badgeId, isEarned, earnedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GamificationBadgesTableData &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.badgeId == this.badgeId &&
          other.isEarned == this.isEarned &&
          other.earnedAt == this.earnedAt);
}

class GamificationBadgesTableCompanion
    extends UpdateCompanion<GamificationBadgesTableData> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<String> badgeId;
  final Value<bool> isEarned;
  final Value<DateTime?> earnedAt;
  final Value<int> rowid;
  const GamificationBadgesTableCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.badgeId = const Value.absent(),
    this.isEarned = const Value.absent(),
    this.earnedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GamificationBadgesTableCompanion.insert({
    required String id,
    required String patientId,
    required String badgeId,
    this.isEarned = const Value.absent(),
    this.earnedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        patientId = Value(patientId),
        badgeId = Value(badgeId);
  static Insertable<GamificationBadgesTableData> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<String>? badgeId,
    Expression<bool>? isEarned,
    Expression<DateTime>? earnedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (badgeId != null) 'badge_id': badgeId,
      if (isEarned != null) 'is_earned': isEarned,
      if (earnedAt != null) 'earned_at': earnedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GamificationBadgesTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? patientId,
      Value<String>? badgeId,
      Value<bool>? isEarned,
      Value<DateTime?>? earnedAt,
      Value<int>? rowid}) {
    return GamificationBadgesTableCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      badgeId: badgeId ?? this.badgeId,
      isEarned: isEarned ?? this.isEarned,
      earnedAt: earnedAt ?? this.earnedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (badgeId.present) {
      map['badge_id'] = Variable<String>(badgeId.value);
    }
    if (isEarned.present) {
      map['is_earned'] = Variable<bool>(isEarned.value);
    }
    if (earnedAt.present) {
      map['earned_at'] = Variable<DateTime>(earnedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GamificationBadgesTableCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('badgeId: $badgeId, ')
          ..write('isEarned: $isEarned, ')
          ..write('earnedAt: $earnedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationsTableTable extends NotificationsTable
    with TableInfo<$NotificationsTableTable, NotificationsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
      'is_read', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_read" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _receivedAtMeta =
      const VerificationMeta('receivedAt');
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
      'received_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _dataJsonMeta =
      const VerificationMeta('dataJson');
  @override
  late final GeneratedColumn<String> dataJson = GeneratedColumn<String>(
      'data_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('{}'));
  @override
  List<GeneratedColumn> get $columns =>
      [id, type, title, body, isRead, receivedAt, dataJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notifications';
  @override
  VerificationContext validateIntegrity(
      Insertable<NotificationsTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('is_read')) {
      context.handle(_isReadMeta,
          isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta));
    }
    if (data.containsKey('received_at')) {
      context.handle(
          _receivedAtMeta,
          receivedAt.isAcceptableOrUnknown(
              data['received_at']!, _receivedAtMeta));
    }
    if (data.containsKey('data_json')) {
      context.handle(_dataJsonMeta,
          dataJson.isAcceptableOrUnknown(data['data_json']!, _dataJsonMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificationsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationsTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      isRead: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_read'])!,
      receivedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}received_at'])!,
      dataJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}data_json'])!,
    );
  }

  @override
  $NotificationsTableTable createAlias(String alias) {
    return $NotificationsTableTable(attachedDatabase, alias);
  }
}

class NotificationsTableData extends DataClass
    implements Insertable<NotificationsTableData> {
  final String id;

  /// NotificationType: reminder | alert | achievement | appointment | system
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime receivedAt;

  /// JSON-encoded FCM data payload for deep-link routing on tap.
  final String dataJson;
  const NotificationsTableData(
      {required this.id,
      required this.type,
      required this.title,
      required this.body,
      required this.isRead,
      required this.receivedAt,
      required this.dataJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['is_read'] = Variable<bool>(isRead);
    map['received_at'] = Variable<DateTime>(receivedAt);
    map['data_json'] = Variable<String>(dataJson);
    return map;
  }

  NotificationsTableCompanion toCompanion(bool nullToAbsent) {
    return NotificationsTableCompanion(
      id: Value(id),
      type: Value(type),
      title: Value(title),
      body: Value(body),
      isRead: Value(isRead),
      receivedAt: Value(receivedAt),
      dataJson: Value(dataJson),
    );
  }

  factory NotificationsTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationsTableData(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      dataJson: serializer.fromJson<String>(json['dataJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'isRead': serializer.toJson<bool>(isRead),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'dataJson': serializer.toJson<String>(dataJson),
    };
  }

  NotificationsTableData copyWith(
          {String? id,
          String? type,
          String? title,
          String? body,
          bool? isRead,
          DateTime? receivedAt,
          String? dataJson}) =>
      NotificationsTableData(
        id: id ?? this.id,
        type: type ?? this.type,
        title: title ?? this.title,
        body: body ?? this.body,
        isRead: isRead ?? this.isRead,
        receivedAt: receivedAt ?? this.receivedAt,
        dataJson: dataJson ?? this.dataJson,
      );
  NotificationsTableData copyWithCompanion(NotificationsTableCompanion data) {
    return NotificationsTableData(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      receivedAt:
          data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      dataJson: data.dataJson.present ? data.dataJson.value : this.dataJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationsTableData(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('isRead: $isRead, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('dataJson: $dataJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, type, title, body, isRead, receivedAt, dataJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationsTableData &&
          other.id == this.id &&
          other.type == this.type &&
          other.title == this.title &&
          other.body == this.body &&
          other.isRead == this.isRead &&
          other.receivedAt == this.receivedAt &&
          other.dataJson == this.dataJson);
}

class NotificationsTableCompanion
    extends UpdateCompanion<NotificationsTableData> {
  final Value<String> id;
  final Value<String> type;
  final Value<String> title;
  final Value<String> body;
  final Value<bool> isRead;
  final Value<DateTime> receivedAt;
  final Value<String> dataJson;
  final Value<int> rowid;
  const NotificationsTableCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.isRead = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.dataJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationsTableCompanion.insert({
    required String id,
    required String type,
    required String title,
    required String body,
    this.isRead = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.dataJson = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        type = Value(type),
        title = Value(title),
        body = Value(body);
  static Insertable<NotificationsTableData> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? title,
    Expression<String>? body,
    Expression<bool>? isRead,
    Expression<DateTime>? receivedAt,
    Expression<String>? dataJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (isRead != null) 'is_read': isRead,
      if (receivedAt != null) 'received_at': receivedAt,
      if (dataJson != null) 'data_json': dataJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationsTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? type,
      Value<String>? title,
      Value<String>? body,
      Value<bool>? isRead,
      Value<DateTime>? receivedAt,
      Value<String>? dataJson,
      Value<int>? rowid}) {
    return NotificationsTableCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      isRead: isRead ?? this.isRead,
      receivedAt: receivedAt ?? this.receivedAt,
      dataJson: dataJson ?? this.dataJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (dataJson.present) {
      map['data_json'] = Variable<String>(dataJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationsTableCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('isRead: $isRead, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('dataJson: $dataJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AdherenceScoresTableTable extends AdherenceScoresTable
    with TableInfo<$AdherenceScoresTableTable, AdherenceScoresTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AdherenceScoresTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _patientIdMeta =
      const VerificationMeta('patientId');
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
      'patient_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES patients (id)'));
  static const VerificationMeta _riskScoreMeta =
      const VerificationMeta('riskScore');
  @override
  late final GeneratedColumn<int> riskScore = GeneratedColumn<int>(
      'risk_score', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _riskLevelMeta =
      const VerificationMeta('riskLevel');
  @override
  late final GeneratedColumn<String> riskLevel = GeneratedColumn<String>(
      'risk_level', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _factorsJsonMeta =
      const VerificationMeta('factorsJson');
  @override
  late final GeneratedColumn<String> factorsJson = GeneratedColumn<String>(
      'factors_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _calculatedAtMeta =
      const VerificationMeta('calculatedAt');
  @override
  late final GeneratedColumn<DateTime> calculatedAt = GeneratedColumn<DateTime>(
      'calculated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, patientId, riskScore, riskLevel, factorsJson, calculatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'adherence_scores';
  @override
  VerificationContext validateIntegrity(
      Insertable<AdherenceScoresTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(_patientIdMeta,
          patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta));
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('risk_score')) {
      context.handle(_riskScoreMeta,
          riskScore.isAcceptableOrUnknown(data['risk_score']!, _riskScoreMeta));
    } else if (isInserting) {
      context.missing(_riskScoreMeta);
    }
    if (data.containsKey('risk_level')) {
      context.handle(_riskLevelMeta,
          riskLevel.isAcceptableOrUnknown(data['risk_level']!, _riskLevelMeta));
    } else if (isInserting) {
      context.missing(_riskLevelMeta);
    }
    if (data.containsKey('factors_json')) {
      context.handle(
          _factorsJsonMeta,
          factorsJson.isAcceptableOrUnknown(
              data['factors_json']!, _factorsJsonMeta));
    }
    if (data.containsKey('calculated_at')) {
      context.handle(
          _calculatedAtMeta,
          calculatedAt.isAcceptableOrUnknown(
              data['calculated_at']!, _calculatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AdherenceScoresTableData map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AdherenceScoresTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      patientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}patient_id'])!,
      riskScore: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}risk_score'])!,
      riskLevel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}risk_level'])!,
      factorsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}factors_json'])!,
      calculatedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}calculated_at'])!,
    );
  }

  @override
  $AdherenceScoresTableTable createAlias(String alias) {
    return $AdherenceScoresTableTable(attachedDatabase, alias);
  }
}

class AdherenceScoresTableData extends DataClass
    implements Insertable<AdherenceScoresTableData> {
  final String id;
  final String patientId;

  /// 0–100. Higher value = higher risk of treatment abandonment.
  final int riskScore;

  /// BAJO | MEDIO | ALTO | CRITICO
  final String riskLevel;

  /// JSON array: [{"factor": "streak_days", "weight": 0.3, "direction": "negative"}]
  final String factorsJson;
  final DateTime calculatedAt;
  const AdherenceScoresTableData(
      {required this.id,
      required this.patientId,
      required this.riskScore,
      required this.riskLevel,
      required this.factorsJson,
      required this.calculatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['risk_score'] = Variable<int>(riskScore);
    map['risk_level'] = Variable<String>(riskLevel);
    map['factors_json'] = Variable<String>(factorsJson);
    map['calculated_at'] = Variable<DateTime>(calculatedAt);
    return map;
  }

  AdherenceScoresTableCompanion toCompanion(bool nullToAbsent) {
    return AdherenceScoresTableCompanion(
      id: Value(id),
      patientId: Value(patientId),
      riskScore: Value(riskScore),
      riskLevel: Value(riskLevel),
      factorsJson: Value(factorsJson),
      calculatedAt: Value(calculatedAt),
    );
  }

  factory AdherenceScoresTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AdherenceScoresTableData(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      riskScore: serializer.fromJson<int>(json['riskScore']),
      riskLevel: serializer.fromJson<String>(json['riskLevel']),
      factorsJson: serializer.fromJson<String>(json['factorsJson']),
      calculatedAt: serializer.fromJson<DateTime>(json['calculatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'riskScore': serializer.toJson<int>(riskScore),
      'riskLevel': serializer.toJson<String>(riskLevel),
      'factorsJson': serializer.toJson<String>(factorsJson),
      'calculatedAt': serializer.toJson<DateTime>(calculatedAt),
    };
  }

  AdherenceScoresTableData copyWith(
          {String? id,
          String? patientId,
          int? riskScore,
          String? riskLevel,
          String? factorsJson,
          DateTime? calculatedAt}) =>
      AdherenceScoresTableData(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        riskScore: riskScore ?? this.riskScore,
        riskLevel: riskLevel ?? this.riskLevel,
        factorsJson: factorsJson ?? this.factorsJson,
        calculatedAt: calculatedAt ?? this.calculatedAt,
      );
  AdherenceScoresTableData copyWithCompanion(
      AdherenceScoresTableCompanion data) {
    return AdherenceScoresTableData(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      riskScore: data.riskScore.present ? data.riskScore.value : this.riskScore,
      riskLevel: data.riskLevel.present ? data.riskLevel.value : this.riskLevel,
      factorsJson:
          data.factorsJson.present ? data.factorsJson.value : this.factorsJson,
      calculatedAt: data.calculatedAt.present
          ? data.calculatedAt.value
          : this.calculatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AdherenceScoresTableData(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('riskScore: $riskScore, ')
          ..write('riskLevel: $riskLevel, ')
          ..write('factorsJson: $factorsJson, ')
          ..write('calculatedAt: $calculatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, patientId, riskScore, riskLevel, factorsJson, calculatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AdherenceScoresTableData &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.riskScore == this.riskScore &&
          other.riskLevel == this.riskLevel &&
          other.factorsJson == this.factorsJson &&
          other.calculatedAt == this.calculatedAt);
}

class AdherenceScoresTableCompanion
    extends UpdateCompanion<AdherenceScoresTableData> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<int> riskScore;
  final Value<String> riskLevel;
  final Value<String> factorsJson;
  final Value<DateTime> calculatedAt;
  final Value<int> rowid;
  const AdherenceScoresTableCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.riskScore = const Value.absent(),
    this.riskLevel = const Value.absent(),
    this.factorsJson = const Value.absent(),
    this.calculatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AdherenceScoresTableCompanion.insert({
    required String id,
    required String patientId,
    required int riskScore,
    required String riskLevel,
    this.factorsJson = const Value.absent(),
    this.calculatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        patientId = Value(patientId),
        riskScore = Value(riskScore),
        riskLevel = Value(riskLevel);
  static Insertable<AdherenceScoresTableData> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<int>? riskScore,
    Expression<String>? riskLevel,
    Expression<String>? factorsJson,
    Expression<DateTime>? calculatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (riskScore != null) 'risk_score': riskScore,
      if (riskLevel != null) 'risk_level': riskLevel,
      if (factorsJson != null) 'factors_json': factorsJson,
      if (calculatedAt != null) 'calculated_at': calculatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AdherenceScoresTableCompanion copyWith(
      {Value<String>? id,
      Value<String>? patientId,
      Value<int>? riskScore,
      Value<String>? riskLevel,
      Value<String>? factorsJson,
      Value<DateTime>? calculatedAt,
      Value<int>? rowid}) {
    return AdherenceScoresTableCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      riskScore: riskScore ?? this.riskScore,
      riskLevel: riskLevel ?? this.riskLevel,
      factorsJson: factorsJson ?? this.factorsJson,
      calculatedAt: calculatedAt ?? this.calculatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (riskScore.present) {
      map['risk_score'] = Variable<int>(riskScore.value);
    }
    if (riskLevel.present) {
      map['risk_level'] = Variable<String>(riskLevel.value);
    }
    if (factorsJson.present) {
      map['factors_json'] = Variable<String>(factorsJson.value);
    }
    if (calculatedAt.present) {
      map['calculated_at'] = Variable<DateTime>(calculatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AdherenceScoresTableCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('riskScore: $riskScore, ')
          ..write('riskLevel: $riskLevel, ')
          ..write('factorsJson: $factorsJson, ')
          ..write('calculatedAt: $calculatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UsersTableTable usersTable = $UsersTableTable(this);
  late final $PatientsTableTable patientsTable = $PatientsTableTable(this);
  late final $ClinicalRecordsTableTable clinicalRecordsTable =
      $ClinicalRecordsTableTable(this);
  late final $AppointmentsTableTable appointmentsTable =
      $AppointmentsTableTable(this);
  late final $FollowUpMilestonesTableTable followUpMilestonesTable =
      $FollowUpMilestonesTableTable(this);
  late final $PhotoRegistryTableTable photoRegistryTable =
      $PhotoRegistryTableTable(this);
  late final $SyncQueueTableTable syncQueueTable = $SyncQueueTableTable(this);
  late final $PhotosTableTable photosTable = $PhotosTableTable(this);
  late final $GamificationEventsTableTable gamificationEventsTable =
      $GamificationEventsTableTable(this);
  late final $GamificationBadgesTableTable gamificationBadgesTable =
      $GamificationBadgesTableTable(this);
  late final $NotificationsTableTable notificationsTable =
      $NotificationsTableTable(this);
  late final $AdherenceScoresTableTable adherenceScoresTable =
      $AdherenceScoresTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        usersTable,
        patientsTable,
        clinicalRecordsTable,
        appointmentsTable,
        followUpMilestonesTable,
        photoRegistryTable,
        syncQueueTable,
        photosTable,
        gamificationEventsTable,
        gamificationBadgesTable,
        notificationsTable,
        adherenceScoresTable
      ];
}

typedef $$UsersTableTableCreateCompanionBuilder = UsersTableCompanion Function({
  required String id,
  required String emailEncrypted,
  required UserRole role,
  Value<String?> jwtToken,
  Value<String?> refreshToken,
  Value<String?> displayNameEncrypted,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$UsersTableTableUpdateCompanionBuilder = UsersTableCompanion Function({
  Value<String> id,
  Value<String> emailEncrypted,
  Value<UserRole> role,
  Value<String?> jwtToken,
  Value<String?> refreshToken,
  Value<String?> displayNameEncrypted,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$UsersTableTableReferences
    extends BaseReferences<_$AppDatabase, $UsersTableTable, UsersTableData> {
  $$UsersTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PatientsTableTable, List<PatientsTableData>>
      _patientsTableRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.patientsTable,
              aliasName: $_aliasNameGenerator(
                  db.usersTable.id, db.patientsTable.userId));

  $$PatientsTableTableProcessedTableManager get patientsTableRefs {
    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_patientsTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$UsersTableTableFilterComposer
    extends Composer<_$AppDatabase, $UsersTableTable> {
  $$UsersTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get emailEncrypted => $composableBuilder(
      column: $table.emailEncrypted,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<UserRole, UserRole, String> get role =>
      $composableBuilder(
          column: $table.role,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get jwtToken => $composableBuilder(
      column: $table.jwtToken, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get refreshToken => $composableBuilder(
      column: $table.refreshToken, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayNameEncrypted => $composableBuilder(
      column: $table.displayNameEncrypted,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> patientsTableRefs(
      Expression<bool> Function($$PatientsTableTableFilterComposer f) f) {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.userId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$UsersTableTableOrderingComposer
    extends Composer<_$AppDatabase, $UsersTableTable> {
  $$UsersTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get emailEncrypted => $composableBuilder(
      column: $table.emailEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jwtToken => $composableBuilder(
      column: $table.jwtToken, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get refreshToken => $composableBuilder(
      column: $table.refreshToken,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayNameEncrypted => $composableBuilder(
      column: $table.displayNameEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$UsersTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $UsersTableTable> {
  $$UsersTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get emailEncrypted => $composableBuilder(
      column: $table.emailEncrypted, builder: (column) => column);

  GeneratedColumnWithTypeConverter<UserRole, String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get jwtToken =>
      $composableBuilder(column: $table.jwtToken, builder: (column) => column);

  GeneratedColumn<String> get refreshToken => $composableBuilder(
      column: $table.refreshToken, builder: (column) => column);

  GeneratedColumn<String> get displayNameEncrypted => $composableBuilder(
      column: $table.displayNameEncrypted, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> patientsTableRefs<T extends Object>(
      Expression<T> Function($$PatientsTableTableAnnotationComposer a) f) {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.userId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$UsersTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $UsersTableTable,
    UsersTableData,
    $$UsersTableTableFilterComposer,
    $$UsersTableTableOrderingComposer,
    $$UsersTableTableAnnotationComposer,
    $$UsersTableTableCreateCompanionBuilder,
    $$UsersTableTableUpdateCompanionBuilder,
    (UsersTableData, $$UsersTableTableReferences),
    UsersTableData,
    PrefetchHooks Function({bool patientsTableRefs})> {
  $$UsersTableTableTableManager(_$AppDatabase db, $UsersTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsersTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsersTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsersTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> emailEncrypted = const Value.absent(),
            Value<UserRole> role = const Value.absent(),
            Value<String?> jwtToken = const Value.absent(),
            Value<String?> refreshToken = const Value.absent(),
            Value<String?> displayNameEncrypted = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UsersTableCompanion(
            id: id,
            emailEncrypted: emailEncrypted,
            role: role,
            jwtToken: jwtToken,
            refreshToken: refreshToken,
            displayNameEncrypted: displayNameEncrypted,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String emailEncrypted,
            required UserRole role,
            Value<String?> jwtToken = const Value.absent(),
            Value<String?> refreshToken = const Value.absent(),
            Value<String?> displayNameEncrypted = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UsersTableCompanion.insert(
            id: id,
            emailEncrypted: emailEncrypted,
            role: role,
            jwtToken: jwtToken,
            refreshToken: refreshToken,
            displayNameEncrypted: displayNameEncrypted,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$UsersTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientsTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (patientsTableRefs) db.patientsTable
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (patientsTableRefs)
                    await $_getPrefetchedData<UsersTableData, $UsersTableTable,
                            PatientsTableData>(
                        currentTable: table,
                        referencedTable: $$UsersTableTableReferences
                            ._patientsTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$UsersTableTableReferences(db, table, p0)
                                .patientsTableRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.userId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$UsersTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $UsersTableTable,
    UsersTableData,
    $$UsersTableTableFilterComposer,
    $$UsersTableTableOrderingComposer,
    $$UsersTableTableAnnotationComposer,
    $$UsersTableTableCreateCompanionBuilder,
    $$UsersTableTableUpdateCompanionBuilder,
    (UsersTableData, $$UsersTableTableReferences),
    UsersTableData,
    PrefetchHooks Function({bool patientsTableRefs})>;
typedef $$PatientsTableTableCreateCompanionBuilder = PatientsTableCompanion
    Function({
  required String id,
  required String userId,
  required String nameEncrypted,
  Value<String?> phoneEncrypted,
  Value<String?> dobEncrypted,
  Value<double?> bmi,
  Value<double?> weightKg,
  Value<double?> heightCm,
  Value<String?> comorbiditiesJson,
  Value<String?> allergiesJson,
  Value<String?> previousSurgeriesJson,
  required LifecycleStage lifecycleStage,
  required CandidacyStatus candidacyStatus,
  Value<String?> assignedDoctorId,
  Value<int> gamificationScore,
  Value<int> currentStreak,
  Value<int> longestStreak,
  Value<String> badgesJson,
  required SyncStatus syncStatus,
  Value<int> versionNumber,
  Value<DateTime> updatedAt,
  Value<DateTime?> lastSyncedAt,
  Value<int> rowid,
});
typedef $$PatientsTableTableUpdateCompanionBuilder = PatientsTableCompanion
    Function({
  Value<String> id,
  Value<String> userId,
  Value<String> nameEncrypted,
  Value<String?> phoneEncrypted,
  Value<String?> dobEncrypted,
  Value<double?> bmi,
  Value<double?> weightKg,
  Value<double?> heightCm,
  Value<String?> comorbiditiesJson,
  Value<String?> allergiesJson,
  Value<String?> previousSurgeriesJson,
  Value<LifecycleStage> lifecycleStage,
  Value<CandidacyStatus> candidacyStatus,
  Value<String?> assignedDoctorId,
  Value<int> gamificationScore,
  Value<int> currentStreak,
  Value<int> longestStreak,
  Value<String> badgesJson,
  Value<SyncStatus> syncStatus,
  Value<int> versionNumber,
  Value<DateTime> updatedAt,
  Value<DateTime?> lastSyncedAt,
  Value<int> rowid,
});

final class $$PatientsTableTableReferences extends BaseReferences<_$AppDatabase,
    $PatientsTableTable, PatientsTableData> {
  $$PatientsTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $UsersTableTable _userIdTable(_$AppDatabase db) =>
      db.usersTable.createAlias(
          $_aliasNameGenerator(db.patientsTable.userId, db.usersTable.id));

  $$UsersTableTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$UsersTableTableTableManager($_db, $_db.usersTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$ClinicalRecordsTableTable,
      List<ClinicalRecordsTableData>> _clinicalRecordsTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.clinicalRecordsTable,
          aliasName: $_aliasNameGenerator(
              db.patientsTable.id, db.clinicalRecordsTable.patientId));

  $$ClinicalRecordsTableTableProcessedTableManager
      get clinicalRecordsTableRefs {
    final manager = $$ClinicalRecordsTableTableTableManager(
            $_db, $_db.clinicalRecordsTable)
        .filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_clinicalRecordsTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$AppointmentsTableTable,
      List<AppointmentsTableData>> _appointmentsTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.appointmentsTable,
          aliasName: $_aliasNameGenerator(
              db.patientsTable.id, db.appointmentsTable.patientId));

  $$AppointmentsTableTableProcessedTableManager get appointmentsTableRefs {
    final manager = $$AppointmentsTableTableTableManager(
            $_db, $_db.appointmentsTable)
        .filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_appointmentsTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$FollowUpMilestonesTableTable,
      List<FollowUpMilestonesTableData>> _followUpMilestonesTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.followUpMilestonesTable,
          aliasName: $_aliasNameGenerator(
              db.patientsTable.id, db.followUpMilestonesTable.patientId));

  $$FollowUpMilestonesTableTableProcessedTableManager
      get followUpMilestonesTableRefs {
    final manager = $$FollowUpMilestonesTableTableTableManager(
            $_db, $_db.followUpMilestonesTable)
        .filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_followUpMilestonesTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PhotoRegistryTableTable,
      List<PhotoRegistryTableData>> _photoRegistryTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.photoRegistryTable,
          aliasName: $_aliasNameGenerator(
              db.patientsTable.id, db.photoRegistryTable.patientId));

  $$PhotoRegistryTableTableProcessedTableManager get photoRegistryTableRefs {
    final manager = $$PhotoRegistryTableTableTableManager(
            $_db, $_db.photoRegistryTable)
        .filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_photoRegistryTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PhotosTableTable, List<PhotosTableData>>
      _photosTableRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.photosTable,
              aliasName: $_aliasNameGenerator(
                  db.patientsTable.id, db.photosTable.patientId));

  $$PhotosTableTableProcessedTableManager get photosTableRefs {
    final manager = $$PhotosTableTableTableManager($_db, $_db.photosTable)
        .filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_photosTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$GamificationEventsTableTable,
      List<GamificationEventsTableData>> _gamificationEventsTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.gamificationEventsTable,
          aliasName: $_aliasNameGenerator(
              db.patientsTable.id, db.gamificationEventsTable.patientId));

  $$GamificationEventsTableTableProcessedTableManager
      get gamificationEventsTableRefs {
    final manager = $$GamificationEventsTableTableTableManager(
            $_db, $_db.gamificationEventsTable)
        .filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_gamificationEventsTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$GamificationBadgesTableTable,
      List<GamificationBadgesTableData>> _gamificationBadgesTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.gamificationBadgesTable,
          aliasName: $_aliasNameGenerator(
              db.patientsTable.id, db.gamificationBadgesTable.patientId));

  $$GamificationBadgesTableTableProcessedTableManager
      get gamificationBadgesTableRefs {
    final manager = $$GamificationBadgesTableTableTableManager(
            $_db, $_db.gamificationBadgesTable)
        .filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_gamificationBadgesTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$AdherenceScoresTableTable,
      List<AdherenceScoresTableData>> _adherenceScoresTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.adherenceScoresTable,
          aliasName: $_aliasNameGenerator(
              db.patientsTable.id, db.adherenceScoresTable.patientId));

  $$AdherenceScoresTableTableProcessedTableManager
      get adherenceScoresTableRefs {
    final manager = $$AdherenceScoresTableTableTableManager(
            $_db, $_db.adherenceScoresTable)
        .filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_adherenceScoresTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PatientsTableTableFilterComposer
    extends Composer<_$AppDatabase, $PatientsTableTable> {
  $$PatientsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nameEncrypted => $composableBuilder(
      column: $table.nameEncrypted, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phoneEncrypted => $composableBuilder(
      column: $table.phoneEncrypted,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dobEncrypted => $composableBuilder(
      column: $table.dobEncrypted, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get bmi => $composableBuilder(
      column: $table.bmi, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get weightKg => $composableBuilder(
      column: $table.weightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get heightCm => $composableBuilder(
      column: $table.heightCm, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get comorbiditiesJson => $composableBuilder(
      column: $table.comorbiditiesJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get allergiesJson => $composableBuilder(
      column: $table.allergiesJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get previousSurgeriesJson => $composableBuilder(
      column: $table.previousSurgeriesJson,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<LifecycleStage, LifecycleStage, String>
      get lifecycleStage => $composableBuilder(
          column: $table.lifecycleStage,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<CandidacyStatus, CandidacyStatus, String>
      get candidacyStatus => $composableBuilder(
          column: $table.candidacyStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get assignedDoctorId => $composableBuilder(
      column: $table.assignedDoctorId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get gamificationScore => $composableBuilder(
      column: $table.gamificationScore,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get currentStreak => $composableBuilder(
      column: $table.currentStreak, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get longestStreak => $composableBuilder(
      column: $table.longestStreak, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get badgesJson => $composableBuilder(
      column: $table.badgesJson, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncStatus, SyncStatus, String>
      get syncStatus => $composableBuilder(
          column: $table.syncStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get versionNumber => $composableBuilder(
      column: $table.versionNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt, builder: (column) => ColumnFilters(column));

  $$UsersTableTableFilterComposer get userId {
    final $$UsersTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.userId,
        referencedTable: $db.usersTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$UsersTableTableFilterComposer(
              $db: $db,
              $table: $db.usersTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> clinicalRecordsTableRefs(
      Expression<bool> Function($$ClinicalRecordsTableTableFilterComposer f)
          f) {
    final $$ClinicalRecordsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.clinicalRecordsTable,
        getReferencedColumn: (t) => t.patientId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ClinicalRecordsTableTableFilterComposer(
              $db: $db,
              $table: $db.clinicalRecordsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> appointmentsTableRefs(
      Expression<bool> Function($$AppointmentsTableTableFilterComposer f) f) {
    final $$AppointmentsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.appointmentsTable,
        getReferencedColumn: (t) => t.patientId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AppointmentsTableTableFilterComposer(
              $db: $db,
              $table: $db.appointmentsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> followUpMilestonesTableRefs(
      Expression<bool> Function($$FollowUpMilestonesTableTableFilterComposer f)
          f) {
    final $$FollowUpMilestonesTableTableFilterComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.followUpMilestonesTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$FollowUpMilestonesTableTableFilterComposer(
                  $db: $db,
                  $table: $db.followUpMilestonesTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<bool> photoRegistryTableRefs(
      Expression<bool> Function($$PhotoRegistryTableTableFilterComposer f) f) {
    final $$PhotoRegistryTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.photoRegistryTable,
        getReferencedColumn: (t) => t.patientId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PhotoRegistryTableTableFilterComposer(
              $db: $db,
              $table: $db.photoRegistryTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> photosTableRefs(
      Expression<bool> Function($$PhotosTableTableFilterComposer f) f) {
    final $$PhotosTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.photosTable,
        getReferencedColumn: (t) => t.patientId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PhotosTableTableFilterComposer(
              $db: $db,
              $table: $db.photosTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> gamificationEventsTableRefs(
      Expression<bool> Function($$GamificationEventsTableTableFilterComposer f)
          f) {
    final $$GamificationEventsTableTableFilterComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.gamificationEventsTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$GamificationEventsTableTableFilterComposer(
                  $db: $db,
                  $table: $db.gamificationEventsTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<bool> gamificationBadgesTableRefs(
      Expression<bool> Function($$GamificationBadgesTableTableFilterComposer f)
          f) {
    final $$GamificationBadgesTableTableFilterComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.gamificationBadgesTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$GamificationBadgesTableTableFilterComposer(
                  $db: $db,
                  $table: $db.gamificationBadgesTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<bool> adherenceScoresTableRefs(
      Expression<bool> Function($$AdherenceScoresTableTableFilterComposer f)
          f) {
    final $$AdherenceScoresTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.adherenceScoresTable,
        getReferencedColumn: (t) => t.patientId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AdherenceScoresTableTableFilterComposer(
              $db: $db,
              $table: $db.adherenceScoresTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$PatientsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PatientsTableTable> {
  $$PatientsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nameEncrypted => $composableBuilder(
      column: $table.nameEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phoneEncrypted => $composableBuilder(
      column: $table.phoneEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dobEncrypted => $composableBuilder(
      column: $table.dobEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get bmi => $composableBuilder(
      column: $table.bmi, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get weightKg => $composableBuilder(
      column: $table.weightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get heightCm => $composableBuilder(
      column: $table.heightCm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get comorbiditiesJson => $composableBuilder(
      column: $table.comorbiditiesJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get allergiesJson => $composableBuilder(
      column: $table.allergiesJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get previousSurgeriesJson => $composableBuilder(
      column: $table.previousSurgeriesJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lifecycleStage => $composableBuilder(
      column: $table.lifecycleStage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get candidacyStatus => $composableBuilder(
      column: $table.candidacyStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assignedDoctorId => $composableBuilder(
      column: $table.assignedDoctorId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get gamificationScore => $composableBuilder(
      column: $table.gamificationScore,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get currentStreak => $composableBuilder(
      column: $table.currentStreak,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get longestStreak => $composableBuilder(
      column: $table.longestStreak,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get badgesJson => $composableBuilder(
      column: $table.badgesJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get versionNumber => $composableBuilder(
      column: $table.versionNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt,
      builder: (column) => ColumnOrderings(column));

  $$UsersTableTableOrderingComposer get userId {
    final $$UsersTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.userId,
        referencedTable: $db.usersTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$UsersTableTableOrderingComposer(
              $db: $db,
              $table: $db.usersTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PatientsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PatientsTableTable> {
  $$PatientsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nameEncrypted => $composableBuilder(
      column: $table.nameEncrypted, builder: (column) => column);

  GeneratedColumn<String> get phoneEncrypted => $composableBuilder(
      column: $table.phoneEncrypted, builder: (column) => column);

  GeneratedColumn<String> get dobEncrypted => $composableBuilder(
      column: $table.dobEncrypted, builder: (column) => column);

  GeneratedColumn<double> get bmi =>
      $composableBuilder(column: $table.bmi, builder: (column) => column);

  GeneratedColumn<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<double> get heightCm =>
      $composableBuilder(column: $table.heightCm, builder: (column) => column);

  GeneratedColumn<String> get comorbiditiesJson => $composableBuilder(
      column: $table.comorbiditiesJson, builder: (column) => column);

  GeneratedColumn<String> get allergiesJson => $composableBuilder(
      column: $table.allergiesJson, builder: (column) => column);

  GeneratedColumn<String> get previousSurgeriesJson => $composableBuilder(
      column: $table.previousSurgeriesJson, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LifecycleStage, String> get lifecycleStage =>
      $composableBuilder(
          column: $table.lifecycleStage, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CandidacyStatus, String>
      get candidacyStatus => $composableBuilder(
          column: $table.candidacyStatus, builder: (column) => column);

  GeneratedColumn<String> get assignedDoctorId => $composableBuilder(
      column: $table.assignedDoctorId, builder: (column) => column);

  GeneratedColumn<int> get gamificationScore => $composableBuilder(
      column: $table.gamificationScore, builder: (column) => column);

  GeneratedColumn<int> get currentStreak => $composableBuilder(
      column: $table.currentStreak, builder: (column) => column);

  GeneratedColumn<int> get longestStreak => $composableBuilder(
      column: $table.longestStreak, builder: (column) => column);

  GeneratedColumn<String> get badgesJson => $composableBuilder(
      column: $table.badgesJson, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncStatus, String> get syncStatus =>
      $composableBuilder(
          column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<int> get versionNumber => $composableBuilder(
      column: $table.versionNumber, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt, builder: (column) => column);

  $$UsersTableTableAnnotationComposer get userId {
    final $$UsersTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.userId,
        referencedTable: $db.usersTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$UsersTableTableAnnotationComposer(
              $db: $db,
              $table: $db.usersTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> clinicalRecordsTableRefs<T extends Object>(
      Expression<T> Function($$ClinicalRecordsTableTableAnnotationComposer a)
          f) {
    final $$ClinicalRecordsTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.clinicalRecordsTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$ClinicalRecordsTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.clinicalRecordsTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> appointmentsTableRefs<T extends Object>(
      Expression<T> Function($$AppointmentsTableTableAnnotationComposer a) f) {
    final $$AppointmentsTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.appointmentsTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$AppointmentsTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.appointmentsTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> followUpMilestonesTableRefs<T extends Object>(
      Expression<T> Function($$FollowUpMilestonesTableTableAnnotationComposer a)
          f) {
    final $$FollowUpMilestonesTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.followUpMilestonesTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$FollowUpMilestonesTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.followUpMilestonesTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> photoRegistryTableRefs<T extends Object>(
      Expression<T> Function($$PhotoRegistryTableTableAnnotationComposer a) f) {
    final $$PhotoRegistryTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.photoRegistryTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$PhotoRegistryTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.photoRegistryTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> photosTableRefs<T extends Object>(
      Expression<T> Function($$PhotosTableTableAnnotationComposer a) f) {
    final $$PhotosTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.photosTable,
        getReferencedColumn: (t) => t.patientId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PhotosTableTableAnnotationComposer(
              $db: $db,
              $table: $db.photosTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> gamificationEventsTableRefs<T extends Object>(
      Expression<T> Function($$GamificationEventsTableTableAnnotationComposer a)
          f) {
    final $$GamificationEventsTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.gamificationEventsTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$GamificationEventsTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.gamificationEventsTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> gamificationBadgesTableRefs<T extends Object>(
      Expression<T> Function($$GamificationBadgesTableTableAnnotationComposer a)
          f) {
    final $$GamificationBadgesTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.gamificationBadgesTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$GamificationBadgesTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.gamificationBadgesTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> adherenceScoresTableRefs<T extends Object>(
      Expression<T> Function($$AdherenceScoresTableTableAnnotationComposer a)
          f) {
    final $$AdherenceScoresTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.adherenceScoresTable,
            getReferencedColumn: (t) => t.patientId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$AdherenceScoresTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.adherenceScoresTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$PatientsTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PatientsTableTable,
    PatientsTableData,
    $$PatientsTableTableFilterComposer,
    $$PatientsTableTableOrderingComposer,
    $$PatientsTableTableAnnotationComposer,
    $$PatientsTableTableCreateCompanionBuilder,
    $$PatientsTableTableUpdateCompanionBuilder,
    (PatientsTableData, $$PatientsTableTableReferences),
    PatientsTableData,
    PrefetchHooks Function(
        {bool userId,
        bool clinicalRecordsTableRefs,
        bool appointmentsTableRefs,
        bool followUpMilestonesTableRefs,
        bool photoRegistryTableRefs,
        bool photosTableRefs,
        bool gamificationEventsTableRefs,
        bool gamificationBadgesTableRefs,
        bool adherenceScoresTableRefs})> {
  $$PatientsTableTableTableManager(_$AppDatabase db, $PatientsTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PatientsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PatientsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PatientsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<String> nameEncrypted = const Value.absent(),
            Value<String?> phoneEncrypted = const Value.absent(),
            Value<String?> dobEncrypted = const Value.absent(),
            Value<double?> bmi = const Value.absent(),
            Value<double?> weightKg = const Value.absent(),
            Value<double?> heightCm = const Value.absent(),
            Value<String?> comorbiditiesJson = const Value.absent(),
            Value<String?> allergiesJson = const Value.absent(),
            Value<String?> previousSurgeriesJson = const Value.absent(),
            Value<LifecycleStage> lifecycleStage = const Value.absent(),
            Value<CandidacyStatus> candidacyStatus = const Value.absent(),
            Value<String?> assignedDoctorId = const Value.absent(),
            Value<int> gamificationScore = const Value.absent(),
            Value<int> currentStreak = const Value.absent(),
            Value<int> longestStreak = const Value.absent(),
            Value<String> badgesJson = const Value.absent(),
            Value<SyncStatus> syncStatus = const Value.absent(),
            Value<int> versionNumber = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> lastSyncedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PatientsTableCompanion(
            id: id,
            userId: userId,
            nameEncrypted: nameEncrypted,
            phoneEncrypted: phoneEncrypted,
            dobEncrypted: dobEncrypted,
            bmi: bmi,
            weightKg: weightKg,
            heightCm: heightCm,
            comorbiditiesJson: comorbiditiesJson,
            allergiesJson: allergiesJson,
            previousSurgeriesJson: previousSurgeriesJson,
            lifecycleStage: lifecycleStage,
            candidacyStatus: candidacyStatus,
            assignedDoctorId: assignedDoctorId,
            gamificationScore: gamificationScore,
            currentStreak: currentStreak,
            longestStreak: longestStreak,
            badgesJson: badgesJson,
            syncStatus: syncStatus,
            versionNumber: versionNumber,
            updatedAt: updatedAt,
            lastSyncedAt: lastSyncedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String userId,
            required String nameEncrypted,
            Value<String?> phoneEncrypted = const Value.absent(),
            Value<String?> dobEncrypted = const Value.absent(),
            Value<double?> bmi = const Value.absent(),
            Value<double?> weightKg = const Value.absent(),
            Value<double?> heightCm = const Value.absent(),
            Value<String?> comorbiditiesJson = const Value.absent(),
            Value<String?> allergiesJson = const Value.absent(),
            Value<String?> previousSurgeriesJson = const Value.absent(),
            required LifecycleStage lifecycleStage,
            required CandidacyStatus candidacyStatus,
            Value<String?> assignedDoctorId = const Value.absent(),
            Value<int> gamificationScore = const Value.absent(),
            Value<int> currentStreak = const Value.absent(),
            Value<int> longestStreak = const Value.absent(),
            Value<String> badgesJson = const Value.absent(),
            required SyncStatus syncStatus,
            Value<int> versionNumber = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> lastSyncedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PatientsTableCompanion.insert(
            id: id,
            userId: userId,
            nameEncrypted: nameEncrypted,
            phoneEncrypted: phoneEncrypted,
            dobEncrypted: dobEncrypted,
            bmi: bmi,
            weightKg: weightKg,
            heightCm: heightCm,
            comorbiditiesJson: comorbiditiesJson,
            allergiesJson: allergiesJson,
            previousSurgeriesJson: previousSurgeriesJson,
            lifecycleStage: lifecycleStage,
            candidacyStatus: candidacyStatus,
            assignedDoctorId: assignedDoctorId,
            gamificationScore: gamificationScore,
            currentStreak: currentStreak,
            longestStreak: longestStreak,
            badgesJson: badgesJson,
            syncStatus: syncStatus,
            versionNumber: versionNumber,
            updatedAt: updatedAt,
            lastSyncedAt: lastSyncedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PatientsTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {userId = false,
              clinicalRecordsTableRefs = false,
              appointmentsTableRefs = false,
              followUpMilestonesTableRefs = false,
              photoRegistryTableRefs = false,
              photosTableRefs = false,
              gamificationEventsTableRefs = false,
              gamificationBadgesTableRefs = false,
              adherenceScoresTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (clinicalRecordsTableRefs) db.clinicalRecordsTable,
                if (appointmentsTableRefs) db.appointmentsTable,
                if (followUpMilestonesTableRefs) db.followUpMilestonesTable,
                if (photoRegistryTableRefs) db.photoRegistryTable,
                if (photosTableRefs) db.photosTable,
                if (gamificationEventsTableRefs) db.gamificationEventsTable,
                if (gamificationBadgesTableRefs) db.gamificationBadgesTable,
                if (adherenceScoresTableRefs) db.adherenceScoresTable
              ],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (userId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.userId,
                    referencedTable:
                        $$PatientsTableTableReferences._userIdTable(db),
                    referencedColumn:
                        $$PatientsTableTableReferences._userIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (clinicalRecordsTableRefs)
                    await $_getPrefetchedData<PatientsTableData,
                            $PatientsTableTable, ClinicalRecordsTableData>(
                        currentTable: table,
                        referencedTable: $$PatientsTableTableReferences
                            ._clinicalRecordsTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PatientsTableTableReferences(db, table, p0)
                                .clinicalRecordsTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.patientId == item.id),
                        typedResults: items),
                  if (appointmentsTableRefs)
                    await $_getPrefetchedData<PatientsTableData,
                            $PatientsTableTable, AppointmentsTableData>(
                        currentTable: table,
                        referencedTable: $$PatientsTableTableReferences
                            ._appointmentsTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PatientsTableTableReferences(db, table, p0)
                                .appointmentsTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.patientId == item.id),
                        typedResults: items),
                  if (followUpMilestonesTableRefs)
                    await $_getPrefetchedData<PatientsTableData,
                            $PatientsTableTable, FollowUpMilestonesTableData>(
                        currentTable: table,
                        referencedTable: $$PatientsTableTableReferences
                            ._followUpMilestonesTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PatientsTableTableReferences(db, table, p0)
                                .followUpMilestonesTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.patientId == item.id),
                        typedResults: items),
                  if (photoRegistryTableRefs)
                    await $_getPrefetchedData<PatientsTableData,
                            $PatientsTableTable, PhotoRegistryTableData>(
                        currentTable: table,
                        referencedTable: $$PatientsTableTableReferences
                            ._photoRegistryTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PatientsTableTableReferences(db, table, p0)
                                .photoRegistryTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.patientId == item.id),
                        typedResults: items),
                  if (photosTableRefs)
                    await $_getPrefetchedData<PatientsTableData,
                            $PatientsTableTable, PhotosTableData>(
                        currentTable: table,
                        referencedTable: $$PatientsTableTableReferences
                            ._photosTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PatientsTableTableReferences(db, table, p0)
                                .photosTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.patientId == item.id),
                        typedResults: items),
                  if (gamificationEventsTableRefs)
                    await $_getPrefetchedData<PatientsTableData,
                            $PatientsTableTable, GamificationEventsTableData>(
                        currentTable: table,
                        referencedTable: $$PatientsTableTableReferences
                            ._gamificationEventsTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PatientsTableTableReferences(db, table, p0)
                                .gamificationEventsTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.patientId == item.id),
                        typedResults: items),
                  if (gamificationBadgesTableRefs)
                    await $_getPrefetchedData<PatientsTableData,
                            $PatientsTableTable, GamificationBadgesTableData>(
                        currentTable: table,
                        referencedTable: $$PatientsTableTableReferences
                            ._gamificationBadgesTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PatientsTableTableReferences(db, table, p0)
                                .gamificationBadgesTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.patientId == item.id),
                        typedResults: items),
                  if (adherenceScoresTableRefs)
                    await $_getPrefetchedData<PatientsTableData,
                            $PatientsTableTable, AdherenceScoresTableData>(
                        currentTable: table,
                        referencedTable: $$PatientsTableTableReferences
                            ._adherenceScoresTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$PatientsTableTableReferences(db, table, p0)
                                .adherenceScoresTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.patientId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$PatientsTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PatientsTableTable,
    PatientsTableData,
    $$PatientsTableTableFilterComposer,
    $$PatientsTableTableOrderingComposer,
    $$PatientsTableTableAnnotationComposer,
    $$PatientsTableTableCreateCompanionBuilder,
    $$PatientsTableTableUpdateCompanionBuilder,
    (PatientsTableData, $$PatientsTableTableReferences),
    PatientsTableData,
    PrefetchHooks Function(
        {bool userId,
        bool clinicalRecordsTableRefs,
        bool appointmentsTableRefs,
        bool followUpMilestonesTableRefs,
        bool photoRegistryTableRefs,
        bool photosTableRefs,
        bool gamificationEventsTableRefs,
        bool gamificationBadgesTableRefs,
        bool adherenceScoresTableRefs})>;
typedef $$ClinicalRecordsTableTableCreateCompanionBuilder
    = ClinicalRecordsTableCompanion Function({
  required String id,
  required String patientId,
  required RecordType recordType,
  required String contentEncrypted,
  Value<String?> summaryEncrypted,
  Value<String?> attachmentsJson,
  Value<String?> createdByDoctorId,
  required DateTime recordDate,
  required SyncStatus syncStatus,
  Value<int> versionNumber,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$ClinicalRecordsTableTableUpdateCompanionBuilder
    = ClinicalRecordsTableCompanion Function({
  Value<String> id,
  Value<String> patientId,
  Value<RecordType> recordType,
  Value<String> contentEncrypted,
  Value<String?> summaryEncrypted,
  Value<String?> attachmentsJson,
  Value<String?> createdByDoctorId,
  Value<DateTime> recordDate,
  Value<SyncStatus> syncStatus,
  Value<int> versionNumber,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$ClinicalRecordsTableTableReferences extends BaseReferences<
    _$AppDatabase, $ClinicalRecordsTableTable, ClinicalRecordsTableData> {
  $$ClinicalRecordsTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTableTable _patientIdTable(_$AppDatabase db) =>
      db.patientsTable.createAlias($_aliasNameGenerator(
          db.clinicalRecordsTable.patientId, db.patientsTable.id));

  $$PatientsTableTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ClinicalRecordsTableTableFilterComposer
    extends Composer<_$AppDatabase, $ClinicalRecordsTableTable> {
  $$ClinicalRecordsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<RecordType, RecordType, String>
      get recordType => $composableBuilder(
          column: $table.recordType,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get contentEncrypted => $composableBuilder(
      column: $table.contentEncrypted,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get summaryEncrypted => $composableBuilder(
      column: $table.summaryEncrypted,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get attachmentsJson => $composableBuilder(
      column: $table.attachmentsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdByDoctorId => $composableBuilder(
      column: $table.createdByDoctorId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get recordDate => $composableBuilder(
      column: $table.recordDate, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncStatus, SyncStatus, String>
      get syncStatus => $composableBuilder(
          column: $table.syncStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get versionNumber => $composableBuilder(
      column: $table.versionNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$PatientsTableTableFilterComposer get patientId {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ClinicalRecordsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ClinicalRecordsTableTable> {
  $$ClinicalRecordsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get recordType => $composableBuilder(
      column: $table.recordType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contentEncrypted => $composableBuilder(
      column: $table.contentEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get summaryEncrypted => $composableBuilder(
      column: $table.summaryEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get attachmentsJson => $composableBuilder(
      column: $table.attachmentsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdByDoctorId => $composableBuilder(
      column: $table.createdByDoctorId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get recordDate => $composableBuilder(
      column: $table.recordDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get versionNumber => $composableBuilder(
      column: $table.versionNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$PatientsTableTableOrderingComposer get patientId {
    final $$PatientsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableOrderingComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ClinicalRecordsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClinicalRecordsTableTable> {
  $$ClinicalRecordsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RecordType, String> get recordType =>
      $composableBuilder(
          column: $table.recordType, builder: (column) => column);

  GeneratedColumn<String> get contentEncrypted => $composableBuilder(
      column: $table.contentEncrypted, builder: (column) => column);

  GeneratedColumn<String> get summaryEncrypted => $composableBuilder(
      column: $table.summaryEncrypted, builder: (column) => column);

  GeneratedColumn<String> get attachmentsJson => $composableBuilder(
      column: $table.attachmentsJson, builder: (column) => column);

  GeneratedColumn<String> get createdByDoctorId => $composableBuilder(
      column: $table.createdByDoctorId, builder: (column) => column);

  GeneratedColumn<DateTime> get recordDate => $composableBuilder(
      column: $table.recordDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncStatus, String> get syncStatus =>
      $composableBuilder(
          column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<int> get versionNumber => $composableBuilder(
      column: $table.versionNumber, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$PatientsTableTableAnnotationComposer get patientId {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ClinicalRecordsTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ClinicalRecordsTableTable,
    ClinicalRecordsTableData,
    $$ClinicalRecordsTableTableFilterComposer,
    $$ClinicalRecordsTableTableOrderingComposer,
    $$ClinicalRecordsTableTableAnnotationComposer,
    $$ClinicalRecordsTableTableCreateCompanionBuilder,
    $$ClinicalRecordsTableTableUpdateCompanionBuilder,
    (ClinicalRecordsTableData, $$ClinicalRecordsTableTableReferences),
    ClinicalRecordsTableData,
    PrefetchHooks Function({bool patientId})> {
  $$ClinicalRecordsTableTableTableManager(
      _$AppDatabase db, $ClinicalRecordsTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClinicalRecordsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClinicalRecordsTableTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClinicalRecordsTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> patientId = const Value.absent(),
            Value<RecordType> recordType = const Value.absent(),
            Value<String> contentEncrypted = const Value.absent(),
            Value<String?> summaryEncrypted = const Value.absent(),
            Value<String?> attachmentsJson = const Value.absent(),
            Value<String?> createdByDoctorId = const Value.absent(),
            Value<DateTime> recordDate = const Value.absent(),
            Value<SyncStatus> syncStatus = const Value.absent(),
            Value<int> versionNumber = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ClinicalRecordsTableCompanion(
            id: id,
            patientId: patientId,
            recordType: recordType,
            contentEncrypted: contentEncrypted,
            summaryEncrypted: summaryEncrypted,
            attachmentsJson: attachmentsJson,
            createdByDoctorId: createdByDoctorId,
            recordDate: recordDate,
            syncStatus: syncStatus,
            versionNumber: versionNumber,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String patientId,
            required RecordType recordType,
            required String contentEncrypted,
            Value<String?> summaryEncrypted = const Value.absent(),
            Value<String?> attachmentsJson = const Value.absent(),
            Value<String?> createdByDoctorId = const Value.absent(),
            required DateTime recordDate,
            required SyncStatus syncStatus,
            Value<int> versionNumber = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ClinicalRecordsTableCompanion.insert(
            id: id,
            patientId: patientId,
            recordType: recordType,
            contentEncrypted: contentEncrypted,
            summaryEncrypted: summaryEncrypted,
            attachmentsJson: attachmentsJson,
            createdByDoctorId: createdByDoctorId,
            recordDate: recordDate,
            syncStatus: syncStatus,
            versionNumber: versionNumber,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$ClinicalRecordsTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (patientId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.patientId,
                    referencedTable: $$ClinicalRecordsTableTableReferences
                        ._patientIdTable(db),
                    referencedColumn: $$ClinicalRecordsTableTableReferences
                        ._patientIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$ClinicalRecordsTableTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $ClinicalRecordsTableTable,
        ClinicalRecordsTableData,
        $$ClinicalRecordsTableTableFilterComposer,
        $$ClinicalRecordsTableTableOrderingComposer,
        $$ClinicalRecordsTableTableAnnotationComposer,
        $$ClinicalRecordsTableTableCreateCompanionBuilder,
        $$ClinicalRecordsTableTableUpdateCompanionBuilder,
        (ClinicalRecordsTableData, $$ClinicalRecordsTableTableReferences),
        ClinicalRecordsTableData,
        PrefetchHooks Function({bool patientId})>;
typedef $$AppointmentsTableTableCreateCompanionBuilder
    = AppointmentsTableCompanion Function({
  required String id,
  required String patientId,
  required String doctorId,
  required DateTime scheduledAt,
  Value<int> durationMinutes,
  required String appointmentType,
  required AppointmentStatus status,
  Value<String?> notesEncrypted,
  Value<String?> locationOrLink,
  required SyncStatus syncStatus,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$AppointmentsTableTableUpdateCompanionBuilder
    = AppointmentsTableCompanion Function({
  Value<String> id,
  Value<String> patientId,
  Value<String> doctorId,
  Value<DateTime> scheduledAt,
  Value<int> durationMinutes,
  Value<String> appointmentType,
  Value<AppointmentStatus> status,
  Value<String?> notesEncrypted,
  Value<String?> locationOrLink,
  Value<SyncStatus> syncStatus,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$AppointmentsTableTableReferences extends BaseReferences<
    _$AppDatabase, $AppointmentsTableTable, AppointmentsTableData> {
  $$AppointmentsTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTableTable _patientIdTable(_$AppDatabase db) =>
      db.patientsTable.createAlias($_aliasNameGenerator(
          db.appointmentsTable.patientId, db.patientsTable.id));

  $$PatientsTableTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$AppointmentsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AppointmentsTableTable> {
  $$AppointmentsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get doctorId => $composableBuilder(
      column: $table.doctorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get scheduledAt => $composableBuilder(
      column: $table.scheduledAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMinutes => $composableBuilder(
      column: $table.durationMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get appointmentType => $composableBuilder(
      column: $table.appointmentType,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<AppointmentStatus, AppointmentStatus, String>
      get status => $composableBuilder(
          column: $table.status,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get notesEncrypted => $composableBuilder(
      column: $table.notesEncrypted,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get locationOrLink => $composableBuilder(
      column: $table.locationOrLink,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncStatus, SyncStatus, String>
      get syncStatus => $composableBuilder(
          column: $table.syncStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$PatientsTableTableFilterComposer get patientId {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AppointmentsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AppointmentsTableTable> {
  $$AppointmentsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get doctorId => $composableBuilder(
      column: $table.doctorId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get scheduledAt => $composableBuilder(
      column: $table.scheduledAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMinutes => $composableBuilder(
      column: $table.durationMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get appointmentType => $composableBuilder(
      column: $table.appointmentType,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notesEncrypted => $composableBuilder(
      column: $table.notesEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get locationOrLink => $composableBuilder(
      column: $table.locationOrLink,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$PatientsTableTableOrderingComposer get patientId {
    final $$PatientsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableOrderingComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AppointmentsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppointmentsTableTable> {
  $$AppointmentsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get doctorId =>
      $composableBuilder(column: $table.doctorId, builder: (column) => column);

  GeneratedColumn<DateTime> get scheduledAt => $composableBuilder(
      column: $table.scheduledAt, builder: (column) => column);

  GeneratedColumn<int> get durationMinutes => $composableBuilder(
      column: $table.durationMinutes, builder: (column) => column);

  GeneratedColumn<String> get appointmentType => $composableBuilder(
      column: $table.appointmentType, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AppointmentStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get notesEncrypted => $composableBuilder(
      column: $table.notesEncrypted, builder: (column) => column);

  GeneratedColumn<String> get locationOrLink => $composableBuilder(
      column: $table.locationOrLink, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncStatus, String> get syncStatus =>
      $composableBuilder(
          column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$PatientsTableTableAnnotationComposer get patientId {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AppointmentsTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AppointmentsTableTable,
    AppointmentsTableData,
    $$AppointmentsTableTableFilterComposer,
    $$AppointmentsTableTableOrderingComposer,
    $$AppointmentsTableTableAnnotationComposer,
    $$AppointmentsTableTableCreateCompanionBuilder,
    $$AppointmentsTableTableUpdateCompanionBuilder,
    (AppointmentsTableData, $$AppointmentsTableTableReferences),
    AppointmentsTableData,
    PrefetchHooks Function({bool patientId})> {
  $$AppointmentsTableTableTableManager(
      _$AppDatabase db, $AppointmentsTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppointmentsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppointmentsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppointmentsTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> patientId = const Value.absent(),
            Value<String> doctorId = const Value.absent(),
            Value<DateTime> scheduledAt = const Value.absent(),
            Value<int> durationMinutes = const Value.absent(),
            Value<String> appointmentType = const Value.absent(),
            Value<AppointmentStatus> status = const Value.absent(),
            Value<String?> notesEncrypted = const Value.absent(),
            Value<String?> locationOrLink = const Value.absent(),
            Value<SyncStatus> syncStatus = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AppointmentsTableCompanion(
            id: id,
            patientId: patientId,
            doctorId: doctorId,
            scheduledAt: scheduledAt,
            durationMinutes: durationMinutes,
            appointmentType: appointmentType,
            status: status,
            notesEncrypted: notesEncrypted,
            locationOrLink: locationOrLink,
            syncStatus: syncStatus,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String patientId,
            required String doctorId,
            required DateTime scheduledAt,
            Value<int> durationMinutes = const Value.absent(),
            required String appointmentType,
            required AppointmentStatus status,
            Value<String?> notesEncrypted = const Value.absent(),
            Value<String?> locationOrLink = const Value.absent(),
            required SyncStatus syncStatus,
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AppointmentsTableCompanion.insert(
            id: id,
            patientId: patientId,
            doctorId: doctorId,
            scheduledAt: scheduledAt,
            durationMinutes: durationMinutes,
            appointmentType: appointmentType,
            status: status,
            notesEncrypted: notesEncrypted,
            locationOrLink: locationOrLink,
            syncStatus: syncStatus,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$AppointmentsTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (patientId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.patientId,
                    referencedTable:
                        $$AppointmentsTableTableReferences._patientIdTable(db),
                    referencedColumn: $$AppointmentsTableTableReferences
                        ._patientIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$AppointmentsTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AppointmentsTableTable,
    AppointmentsTableData,
    $$AppointmentsTableTableFilterComposer,
    $$AppointmentsTableTableOrderingComposer,
    $$AppointmentsTableTableAnnotationComposer,
    $$AppointmentsTableTableCreateCompanionBuilder,
    $$AppointmentsTableTableUpdateCompanionBuilder,
    (AppointmentsTableData, $$AppointmentsTableTableReferences),
    AppointmentsTableData,
    PrefetchHooks Function({bool patientId})>;
typedef $$FollowUpMilestonesTableTableCreateCompanionBuilder
    = FollowUpMilestonesTableCompanion Function({
  required String id,
  required String patientId,
  required int monthNumber,
  required DateTime dueDate,
  Value<DateTime?> completedAt,
  Value<String> checklistJson,
  Value<String?> symptomsJson,
  Value<double?> weightAtMilestone,
  Value<String> status,
  required SyncStatus syncStatus,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$FollowUpMilestonesTableTableUpdateCompanionBuilder
    = FollowUpMilestonesTableCompanion Function({
  Value<String> id,
  Value<String> patientId,
  Value<int> monthNumber,
  Value<DateTime> dueDate,
  Value<DateTime?> completedAt,
  Value<String> checklistJson,
  Value<String?> symptomsJson,
  Value<double?> weightAtMilestone,
  Value<String> status,
  Value<SyncStatus> syncStatus,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$FollowUpMilestonesTableTableReferences extends BaseReferences<
    _$AppDatabase, $FollowUpMilestonesTableTable, FollowUpMilestonesTableData> {
  $$FollowUpMilestonesTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTableTable _patientIdTable(_$AppDatabase db) =>
      db.patientsTable.createAlias($_aliasNameGenerator(
          db.followUpMilestonesTable.patientId, db.patientsTable.id));

  $$PatientsTableTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FollowUpMilestonesTableTableFilterComposer
    extends Composer<_$AppDatabase, $FollowUpMilestonesTableTable> {
  $$FollowUpMilestonesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get monthNumber => $composableBuilder(
      column: $table.monthNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
      column: $table.dueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get checklistJson => $composableBuilder(
      column: $table.checklistJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get symptomsJson => $composableBuilder(
      column: $table.symptomsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get weightAtMilestone => $composableBuilder(
      column: $table.weightAtMilestone,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncStatus, SyncStatus, String>
      get syncStatus => $composableBuilder(
          column: $table.syncStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$PatientsTableTableFilterComposer get patientId {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FollowUpMilestonesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FollowUpMilestonesTableTable> {
  $$FollowUpMilestonesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get monthNumber => $composableBuilder(
      column: $table.monthNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
      column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get checklistJson => $composableBuilder(
      column: $table.checklistJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get symptomsJson => $composableBuilder(
      column: $table.symptomsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get weightAtMilestone => $composableBuilder(
      column: $table.weightAtMilestone,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$PatientsTableTableOrderingComposer get patientId {
    final $$PatientsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableOrderingComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FollowUpMilestonesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FollowUpMilestonesTableTable> {
  $$FollowUpMilestonesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get monthNumber => $composableBuilder(
      column: $table.monthNumber, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => column);

  GeneratedColumn<String> get checklistJson => $composableBuilder(
      column: $table.checklistJson, builder: (column) => column);

  GeneratedColumn<String> get symptomsJson => $composableBuilder(
      column: $table.symptomsJson, builder: (column) => column);

  GeneratedColumn<double> get weightAtMilestone => $composableBuilder(
      column: $table.weightAtMilestone, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncStatus, String> get syncStatus =>
      $composableBuilder(
          column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$PatientsTableTableAnnotationComposer get patientId {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FollowUpMilestonesTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FollowUpMilestonesTableTable,
    FollowUpMilestonesTableData,
    $$FollowUpMilestonesTableTableFilterComposer,
    $$FollowUpMilestonesTableTableOrderingComposer,
    $$FollowUpMilestonesTableTableAnnotationComposer,
    $$FollowUpMilestonesTableTableCreateCompanionBuilder,
    $$FollowUpMilestonesTableTableUpdateCompanionBuilder,
    (FollowUpMilestonesTableData, $$FollowUpMilestonesTableTableReferences),
    FollowUpMilestonesTableData,
    PrefetchHooks Function({bool patientId})> {
  $$FollowUpMilestonesTableTableTableManager(
      _$AppDatabase db, $FollowUpMilestonesTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FollowUpMilestonesTableTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$FollowUpMilestonesTableTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FollowUpMilestonesTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> patientId = const Value.absent(),
            Value<int> monthNumber = const Value.absent(),
            Value<DateTime> dueDate = const Value.absent(),
            Value<DateTime?> completedAt = const Value.absent(),
            Value<String> checklistJson = const Value.absent(),
            Value<String?> symptomsJson = const Value.absent(),
            Value<double?> weightAtMilestone = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<SyncStatus> syncStatus = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FollowUpMilestonesTableCompanion(
            id: id,
            patientId: patientId,
            monthNumber: monthNumber,
            dueDate: dueDate,
            completedAt: completedAt,
            checklistJson: checklistJson,
            symptomsJson: symptomsJson,
            weightAtMilestone: weightAtMilestone,
            status: status,
            syncStatus: syncStatus,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String patientId,
            required int monthNumber,
            required DateTime dueDate,
            Value<DateTime?> completedAt = const Value.absent(),
            Value<String> checklistJson = const Value.absent(),
            Value<String?> symptomsJson = const Value.absent(),
            Value<double?> weightAtMilestone = const Value.absent(),
            Value<String> status = const Value.absent(),
            required SyncStatus syncStatus,
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FollowUpMilestonesTableCompanion.insert(
            id: id,
            patientId: patientId,
            monthNumber: monthNumber,
            dueDate: dueDate,
            completedAt: completedAt,
            checklistJson: checklistJson,
            symptomsJson: symptomsJson,
            weightAtMilestone: weightAtMilestone,
            status: status,
            syncStatus: syncStatus,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$FollowUpMilestonesTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (patientId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.patientId,
                    referencedTable: $$FollowUpMilestonesTableTableReferences
                        ._patientIdTable(db),
                    referencedColumn: $$FollowUpMilestonesTableTableReferences
                        ._patientIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$FollowUpMilestonesTableTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $FollowUpMilestonesTableTable,
        FollowUpMilestonesTableData,
        $$FollowUpMilestonesTableTableFilterComposer,
        $$FollowUpMilestonesTableTableOrderingComposer,
        $$FollowUpMilestonesTableTableAnnotationComposer,
        $$FollowUpMilestonesTableTableCreateCompanionBuilder,
        $$FollowUpMilestonesTableTableUpdateCompanionBuilder,
        (FollowUpMilestonesTableData, $$FollowUpMilestonesTableTableReferences),
        FollowUpMilestonesTableData,
        PrefetchHooks Function({bool patientId})>;
typedef $$PhotoRegistryTableTableCreateCompanionBuilder
    = PhotoRegistryTableCompanion Function({
  required String id,
  required String patientId,
  required String imagePathEncrypted,
  required String sha256Hash,
  required String bodyZone,
  required String capturedAt,
  Value<String?> notes,
  required SyncStatus syncStatus,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$PhotoRegistryTableTableUpdateCompanionBuilder
    = PhotoRegistryTableCompanion Function({
  Value<String> id,
  Value<String> patientId,
  Value<String> imagePathEncrypted,
  Value<String> sha256Hash,
  Value<String> bodyZone,
  Value<String> capturedAt,
  Value<String?> notes,
  Value<SyncStatus> syncStatus,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$PhotoRegistryTableTableReferences extends BaseReferences<
    _$AppDatabase, $PhotoRegistryTableTable, PhotoRegistryTableData> {
  $$PhotoRegistryTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTableTable _patientIdTable(_$AppDatabase db) =>
      db.patientsTable.createAlias($_aliasNameGenerator(
          db.photoRegistryTable.patientId, db.patientsTable.id));

  $$PatientsTableTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PhotoRegistryTableTableFilterComposer
    extends Composer<_$AppDatabase, $PhotoRegistryTableTable> {
  $$PhotoRegistryTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imagePathEncrypted => $composableBuilder(
      column: $table.imagePathEncrypted,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sha256Hash => $composableBuilder(
      column: $table.sha256Hash, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bodyZone => $composableBuilder(
      column: $table.bodyZone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get capturedAt => $composableBuilder(
      column: $table.capturedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncStatus, SyncStatus, String>
      get syncStatus => $composableBuilder(
          column: $table.syncStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$PatientsTableTableFilterComposer get patientId {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PhotoRegistryTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PhotoRegistryTableTable> {
  $$PhotoRegistryTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imagePathEncrypted => $composableBuilder(
      column: $table.imagePathEncrypted,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sha256Hash => $composableBuilder(
      column: $table.sha256Hash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bodyZone => $composableBuilder(
      column: $table.bodyZone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get capturedAt => $composableBuilder(
      column: $table.capturedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$PatientsTableTableOrderingComposer get patientId {
    final $$PatientsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableOrderingComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PhotoRegistryTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PhotoRegistryTableTable> {
  $$PhotoRegistryTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get imagePathEncrypted => $composableBuilder(
      column: $table.imagePathEncrypted, builder: (column) => column);

  GeneratedColumn<String> get sha256Hash => $composableBuilder(
      column: $table.sha256Hash, builder: (column) => column);

  GeneratedColumn<String> get bodyZone =>
      $composableBuilder(column: $table.bodyZone, builder: (column) => column);

  GeneratedColumn<String> get capturedAt => $composableBuilder(
      column: $table.capturedAt, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncStatus, String> get syncStatus =>
      $composableBuilder(
          column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$PatientsTableTableAnnotationComposer get patientId {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PhotoRegistryTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PhotoRegistryTableTable,
    PhotoRegistryTableData,
    $$PhotoRegistryTableTableFilterComposer,
    $$PhotoRegistryTableTableOrderingComposer,
    $$PhotoRegistryTableTableAnnotationComposer,
    $$PhotoRegistryTableTableCreateCompanionBuilder,
    $$PhotoRegistryTableTableUpdateCompanionBuilder,
    (PhotoRegistryTableData, $$PhotoRegistryTableTableReferences),
    PhotoRegistryTableData,
    PrefetchHooks Function({bool patientId})> {
  $$PhotoRegistryTableTableTableManager(
      _$AppDatabase db, $PhotoRegistryTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PhotoRegistryTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PhotoRegistryTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PhotoRegistryTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> patientId = const Value.absent(),
            Value<String> imagePathEncrypted = const Value.absent(),
            Value<String> sha256Hash = const Value.absent(),
            Value<String> bodyZone = const Value.absent(),
            Value<String> capturedAt = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<SyncStatus> syncStatus = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PhotoRegistryTableCompanion(
            id: id,
            patientId: patientId,
            imagePathEncrypted: imagePathEncrypted,
            sha256Hash: sha256Hash,
            bodyZone: bodyZone,
            capturedAt: capturedAt,
            notes: notes,
            syncStatus: syncStatus,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String patientId,
            required String imagePathEncrypted,
            required String sha256Hash,
            required String bodyZone,
            required String capturedAt,
            Value<String?> notes = const Value.absent(),
            required SyncStatus syncStatus,
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PhotoRegistryTableCompanion.insert(
            id: id,
            patientId: patientId,
            imagePathEncrypted: imagePathEncrypted,
            sha256Hash: sha256Hash,
            bodyZone: bodyZone,
            capturedAt: capturedAt,
            notes: notes,
            syncStatus: syncStatus,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PhotoRegistryTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (patientId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.patientId,
                    referencedTable:
                        $$PhotoRegistryTableTableReferences._patientIdTable(db),
                    referencedColumn: $$PhotoRegistryTableTableReferences
                        ._patientIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$PhotoRegistryTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PhotoRegistryTableTable,
    PhotoRegistryTableData,
    $$PhotoRegistryTableTableFilterComposer,
    $$PhotoRegistryTableTableOrderingComposer,
    $$PhotoRegistryTableTableAnnotationComposer,
    $$PhotoRegistryTableTableCreateCompanionBuilder,
    $$PhotoRegistryTableTableUpdateCompanionBuilder,
    (PhotoRegistryTableData, $$PhotoRegistryTableTableReferences),
    PhotoRegistryTableData,
    PrefetchHooks Function({bool patientId})>;
typedef $$SyncQueueTableTableCreateCompanionBuilder = SyncQueueTableCompanion
    Function({
  Value<int> id,
  required String entityType,
  required String entityId,
  required SyncOperation operation,
  required String payloadJson,
  Value<int> retryCount,
  Value<DateTime> nextRetryAt,
  required SyncStatus status,
  Value<String?> errorMessage,
  Value<DateTime> createdAt,
  Value<DateTime?> processedAt,
});
typedef $$SyncQueueTableTableUpdateCompanionBuilder = SyncQueueTableCompanion
    Function({
  Value<int> id,
  Value<String> entityType,
  Value<String> entityId,
  Value<SyncOperation> operation,
  Value<String> payloadJson,
  Value<int> retryCount,
  Value<DateTime> nextRetryAt,
  Value<SyncStatus> status,
  Value<String?> errorMessage,
  Value<DateTime> createdAt,
  Value<DateTime?> processedAt,
});

class $$SyncQueueTableTableFilterComposer
    extends Composer<_$AppDatabase, $SyncQueueTableTable> {
  $$SyncQueueTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncOperation, SyncOperation, String>
      get operation => $composableBuilder(
          column: $table.operation,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
      column: $table.nextRetryAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncStatus, SyncStatus, String> get status =>
      $composableBuilder(
          column: $table.status,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get errorMessage => $composableBuilder(
      column: $table.errorMessage, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get processedAt => $composableBuilder(
      column: $table.processedAt, builder: (column) => ColumnFilters(column));
}

class $$SyncQueueTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncQueueTableTable> {
  $$SyncQueueTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operation => $composableBuilder(
      column: $table.operation, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
      column: $table.nextRetryAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get errorMessage => $composableBuilder(
      column: $table.errorMessage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get processedAt => $composableBuilder(
      column: $table.processedAt, builder: (column) => ColumnOrderings(column));
}

class $$SyncQueueTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncQueueTableTable> {
  $$SyncQueueTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncOperation, String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => column);

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
      column: $table.nextRetryAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get errorMessage => $composableBuilder(
      column: $table.errorMessage, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get processedAt => $composableBuilder(
      column: $table.processedAt, builder: (column) => column);
}

class $$SyncQueueTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncQueueTableTable,
    SyncQueueTableData,
    $$SyncQueueTableTableFilterComposer,
    $$SyncQueueTableTableOrderingComposer,
    $$SyncQueueTableTableAnnotationComposer,
    $$SyncQueueTableTableCreateCompanionBuilder,
    $$SyncQueueTableTableUpdateCompanionBuilder,
    (
      SyncQueueTableData,
      BaseReferences<_$AppDatabase, $SyncQueueTableTable, SyncQueueTableData>
    ),
    SyncQueueTableData,
    PrefetchHooks Function()> {
  $$SyncQueueTableTableTableManager(
      _$AppDatabase db, $SyncQueueTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncQueueTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncQueueTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncQueueTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> entityType = const Value.absent(),
            Value<String> entityId = const Value.absent(),
            Value<SyncOperation> operation = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<int> retryCount = const Value.absent(),
            Value<DateTime> nextRetryAt = const Value.absent(),
            Value<SyncStatus> status = const Value.absent(),
            Value<String?> errorMessage = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> processedAt = const Value.absent(),
          }) =>
              SyncQueueTableCompanion(
            id: id,
            entityType: entityType,
            entityId: entityId,
            operation: operation,
            payloadJson: payloadJson,
            retryCount: retryCount,
            nextRetryAt: nextRetryAt,
            status: status,
            errorMessage: errorMessage,
            createdAt: createdAt,
            processedAt: processedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String entityType,
            required String entityId,
            required SyncOperation operation,
            required String payloadJson,
            Value<int> retryCount = const Value.absent(),
            Value<DateTime> nextRetryAt = const Value.absent(),
            required SyncStatus status,
            Value<String?> errorMessage = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> processedAt = const Value.absent(),
          }) =>
              SyncQueueTableCompanion.insert(
            id: id,
            entityType: entityType,
            entityId: entityId,
            operation: operation,
            payloadJson: payloadJson,
            retryCount: retryCount,
            nextRetryAt: nextRetryAt,
            status: status,
            errorMessage: errorMessage,
            createdAt: createdAt,
            processedAt: processedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncQueueTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncQueueTableTable,
    SyncQueueTableData,
    $$SyncQueueTableTableFilterComposer,
    $$SyncQueueTableTableOrderingComposer,
    $$SyncQueueTableTableAnnotationComposer,
    $$SyncQueueTableTableCreateCompanionBuilder,
    $$SyncQueueTableTableUpdateCompanionBuilder,
    (
      SyncQueueTableData,
      BaseReferences<_$AppDatabase, $SyncQueueTableTable, SyncQueueTableData>
    ),
    SyncQueueTableData,
    PrefetchHooks Function()>;
typedef $$PhotosTableTableCreateCompanionBuilder = PhotosTableCompanion
    Function({
  required String id,
  required String patientId,
  required String photoType,
  required String localPath,
  required String sha256Hash,
  Value<DateTime> takenAt,
  Value<double?> weightAtTime,
  required String lifecycleStage,
  required SyncStatus syncStatus,
  Value<DateTime?> syncedAt,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$PhotosTableTableUpdateCompanionBuilder = PhotosTableCompanion
    Function({
  Value<String> id,
  Value<String> patientId,
  Value<String> photoType,
  Value<String> localPath,
  Value<String> sha256Hash,
  Value<DateTime> takenAt,
  Value<double?> weightAtTime,
  Value<String> lifecycleStage,
  Value<SyncStatus> syncStatus,
  Value<DateTime?> syncedAt,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$PhotosTableTableReferences
    extends BaseReferences<_$AppDatabase, $PhotosTableTable, PhotosTableData> {
  $$PhotosTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTableTable _patientIdTable(_$AppDatabase db) =>
      db.patientsTable.createAlias(
          $_aliasNameGenerator(db.photosTable.patientId, db.patientsTable.id));

  $$PatientsTableTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PhotosTableTableFilterComposer
    extends Composer<_$AppDatabase, $PhotosTableTable> {
  $$PhotosTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get photoType => $composableBuilder(
      column: $table.photoType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localPath => $composableBuilder(
      column: $table.localPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sha256Hash => $composableBuilder(
      column: $table.sha256Hash, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
      column: $table.takenAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get weightAtTime => $composableBuilder(
      column: $table.weightAtTime, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lifecycleStage => $composableBuilder(
      column: $table.lifecycleStage,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncStatus, SyncStatus, String>
      get syncStatus => $composableBuilder(
          column: $table.syncStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$PatientsTableTableFilterComposer get patientId {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PhotosTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PhotosTableTable> {
  $$PhotosTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get photoType => $composableBuilder(
      column: $table.photoType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localPath => $composableBuilder(
      column: $table.localPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sha256Hash => $composableBuilder(
      column: $table.sha256Hash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
      column: $table.takenAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get weightAtTime => $composableBuilder(
      column: $table.weightAtTime,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lifecycleStage => $composableBuilder(
      column: $table.lifecycleStage,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$PatientsTableTableOrderingComposer get patientId {
    final $$PatientsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableOrderingComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PhotosTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PhotosTableTable> {
  $$PhotosTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get photoType =>
      $composableBuilder(column: $table.photoType, builder: (column) => column);

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get sha256Hash => $composableBuilder(
      column: $table.sha256Hash, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  GeneratedColumn<double> get weightAtTime => $composableBuilder(
      column: $table.weightAtTime, builder: (column) => column);

  GeneratedColumn<String> get lifecycleStage => $composableBuilder(
      column: $table.lifecycleStage, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncStatus, String> get syncStatus =>
      $composableBuilder(
          column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$PatientsTableTableAnnotationComposer get patientId {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PhotosTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PhotosTableTable,
    PhotosTableData,
    $$PhotosTableTableFilterComposer,
    $$PhotosTableTableOrderingComposer,
    $$PhotosTableTableAnnotationComposer,
    $$PhotosTableTableCreateCompanionBuilder,
    $$PhotosTableTableUpdateCompanionBuilder,
    (PhotosTableData, $$PhotosTableTableReferences),
    PhotosTableData,
    PrefetchHooks Function({bool patientId})> {
  $$PhotosTableTableTableManager(_$AppDatabase db, $PhotosTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PhotosTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PhotosTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PhotosTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> patientId = const Value.absent(),
            Value<String> photoType = const Value.absent(),
            Value<String> localPath = const Value.absent(),
            Value<String> sha256Hash = const Value.absent(),
            Value<DateTime> takenAt = const Value.absent(),
            Value<double?> weightAtTime = const Value.absent(),
            Value<String> lifecycleStage = const Value.absent(),
            Value<SyncStatus> syncStatus = const Value.absent(),
            Value<DateTime?> syncedAt = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PhotosTableCompanion(
            id: id,
            patientId: patientId,
            photoType: photoType,
            localPath: localPath,
            sha256Hash: sha256Hash,
            takenAt: takenAt,
            weightAtTime: weightAtTime,
            lifecycleStage: lifecycleStage,
            syncStatus: syncStatus,
            syncedAt: syncedAt,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String patientId,
            required String photoType,
            required String localPath,
            required String sha256Hash,
            Value<DateTime> takenAt = const Value.absent(),
            Value<double?> weightAtTime = const Value.absent(),
            required String lifecycleStage,
            required SyncStatus syncStatus,
            Value<DateTime?> syncedAt = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PhotosTableCompanion.insert(
            id: id,
            patientId: patientId,
            photoType: photoType,
            localPath: localPath,
            sha256Hash: sha256Hash,
            takenAt: takenAt,
            weightAtTime: weightAtTime,
            lifecycleStage: lifecycleStage,
            syncStatus: syncStatus,
            syncedAt: syncedAt,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PhotosTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (patientId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.patientId,
                    referencedTable:
                        $$PhotosTableTableReferences._patientIdTable(db),
                    referencedColumn:
                        $$PhotosTableTableReferences._patientIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$PhotosTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PhotosTableTable,
    PhotosTableData,
    $$PhotosTableTableFilterComposer,
    $$PhotosTableTableOrderingComposer,
    $$PhotosTableTableAnnotationComposer,
    $$PhotosTableTableCreateCompanionBuilder,
    $$PhotosTableTableUpdateCompanionBuilder,
    (PhotosTableData, $$PhotosTableTableReferences),
    PhotosTableData,
    PrefetchHooks Function({bool patientId})>;
typedef $$GamificationEventsTableTableCreateCompanionBuilder
    = GamificationEventsTableCompanion Function({
  required String id,
  required String patientId,
  required String eventType,
  required int pointsEarned,
  Value<DateTime> createdAt,
  required SyncStatus syncStatus,
  Value<int> rowid,
});
typedef $$GamificationEventsTableTableUpdateCompanionBuilder
    = GamificationEventsTableCompanion Function({
  Value<String> id,
  Value<String> patientId,
  Value<String> eventType,
  Value<int> pointsEarned,
  Value<DateTime> createdAt,
  Value<SyncStatus> syncStatus,
  Value<int> rowid,
});

final class $$GamificationEventsTableTableReferences extends BaseReferences<
    _$AppDatabase, $GamificationEventsTableTable, GamificationEventsTableData> {
  $$GamificationEventsTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTableTable _patientIdTable(_$AppDatabase db) =>
      db.patientsTable.createAlias($_aliasNameGenerator(
          db.gamificationEventsTable.patientId, db.patientsTable.id));

  $$PatientsTableTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$GamificationEventsTableTableFilterComposer
    extends Composer<_$AppDatabase, $GamificationEventsTableTable> {
  $$GamificationEventsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get eventType => $composableBuilder(
      column: $table.eventType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pointsEarned => $composableBuilder(
      column: $table.pointsEarned, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncStatus, SyncStatus, String>
      get syncStatus => $composableBuilder(
          column: $table.syncStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  $$PatientsTableTableFilterComposer get patientId {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$GamificationEventsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $GamificationEventsTableTable> {
  $$GamificationEventsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get eventType => $composableBuilder(
      column: $table.eventType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pointsEarned => $composableBuilder(
      column: $table.pointsEarned,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  $$PatientsTableTableOrderingComposer get patientId {
    final $$PatientsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableOrderingComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$GamificationEventsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $GamificationEventsTableTable> {
  $$GamificationEventsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<int> get pointsEarned => $composableBuilder(
      column: $table.pointsEarned, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncStatus, String> get syncStatus =>
      $composableBuilder(
          column: $table.syncStatus, builder: (column) => column);

  $$PatientsTableTableAnnotationComposer get patientId {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$GamificationEventsTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $GamificationEventsTableTable,
    GamificationEventsTableData,
    $$GamificationEventsTableTableFilterComposer,
    $$GamificationEventsTableTableOrderingComposer,
    $$GamificationEventsTableTableAnnotationComposer,
    $$GamificationEventsTableTableCreateCompanionBuilder,
    $$GamificationEventsTableTableUpdateCompanionBuilder,
    (GamificationEventsTableData, $$GamificationEventsTableTableReferences),
    GamificationEventsTableData,
    PrefetchHooks Function({bool patientId})> {
  $$GamificationEventsTableTableTableManager(
      _$AppDatabase db, $GamificationEventsTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GamificationEventsTableTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$GamificationEventsTableTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GamificationEventsTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> patientId = const Value.absent(),
            Value<String> eventType = const Value.absent(),
            Value<int> pointsEarned = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<SyncStatus> syncStatus = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GamificationEventsTableCompanion(
            id: id,
            patientId: patientId,
            eventType: eventType,
            pointsEarned: pointsEarned,
            createdAt: createdAt,
            syncStatus: syncStatus,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String patientId,
            required String eventType,
            required int pointsEarned,
            Value<DateTime> createdAt = const Value.absent(),
            required SyncStatus syncStatus,
            Value<int> rowid = const Value.absent(),
          }) =>
              GamificationEventsTableCompanion.insert(
            id: id,
            patientId: patientId,
            eventType: eventType,
            pointsEarned: pointsEarned,
            createdAt: createdAt,
            syncStatus: syncStatus,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$GamificationEventsTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (patientId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.patientId,
                    referencedTable: $$GamificationEventsTableTableReferences
                        ._patientIdTable(db),
                    referencedColumn: $$GamificationEventsTableTableReferences
                        ._patientIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$GamificationEventsTableTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $GamificationEventsTableTable,
        GamificationEventsTableData,
        $$GamificationEventsTableTableFilterComposer,
        $$GamificationEventsTableTableOrderingComposer,
        $$GamificationEventsTableTableAnnotationComposer,
        $$GamificationEventsTableTableCreateCompanionBuilder,
        $$GamificationEventsTableTableUpdateCompanionBuilder,
        (GamificationEventsTableData, $$GamificationEventsTableTableReferences),
        GamificationEventsTableData,
        PrefetchHooks Function({bool patientId})>;
typedef $$GamificationBadgesTableTableCreateCompanionBuilder
    = GamificationBadgesTableCompanion Function({
  required String id,
  required String patientId,
  required String badgeId,
  Value<bool> isEarned,
  Value<DateTime?> earnedAt,
  Value<int> rowid,
});
typedef $$GamificationBadgesTableTableUpdateCompanionBuilder
    = GamificationBadgesTableCompanion Function({
  Value<String> id,
  Value<String> patientId,
  Value<String> badgeId,
  Value<bool> isEarned,
  Value<DateTime?> earnedAt,
  Value<int> rowid,
});

final class $$GamificationBadgesTableTableReferences extends BaseReferences<
    _$AppDatabase, $GamificationBadgesTableTable, GamificationBadgesTableData> {
  $$GamificationBadgesTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTableTable _patientIdTable(_$AppDatabase db) =>
      db.patientsTable.createAlias($_aliasNameGenerator(
          db.gamificationBadgesTable.patientId, db.patientsTable.id));

  $$PatientsTableTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$GamificationBadgesTableTableFilterComposer
    extends Composer<_$AppDatabase, $GamificationBadgesTableTable> {
  $$GamificationBadgesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get badgeId => $composableBuilder(
      column: $table.badgeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isEarned => $composableBuilder(
      column: $table.isEarned, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get earnedAt => $composableBuilder(
      column: $table.earnedAt, builder: (column) => ColumnFilters(column));

  $$PatientsTableTableFilterComposer get patientId {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$GamificationBadgesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $GamificationBadgesTableTable> {
  $$GamificationBadgesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get badgeId => $composableBuilder(
      column: $table.badgeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isEarned => $composableBuilder(
      column: $table.isEarned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get earnedAt => $composableBuilder(
      column: $table.earnedAt, builder: (column) => ColumnOrderings(column));

  $$PatientsTableTableOrderingComposer get patientId {
    final $$PatientsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableOrderingComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$GamificationBadgesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $GamificationBadgesTableTable> {
  $$GamificationBadgesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get badgeId =>
      $composableBuilder(column: $table.badgeId, builder: (column) => column);

  GeneratedColumn<bool> get isEarned =>
      $composableBuilder(column: $table.isEarned, builder: (column) => column);

  GeneratedColumn<DateTime> get earnedAt =>
      $composableBuilder(column: $table.earnedAt, builder: (column) => column);

  $$PatientsTableTableAnnotationComposer get patientId {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$GamificationBadgesTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $GamificationBadgesTableTable,
    GamificationBadgesTableData,
    $$GamificationBadgesTableTableFilterComposer,
    $$GamificationBadgesTableTableOrderingComposer,
    $$GamificationBadgesTableTableAnnotationComposer,
    $$GamificationBadgesTableTableCreateCompanionBuilder,
    $$GamificationBadgesTableTableUpdateCompanionBuilder,
    (GamificationBadgesTableData, $$GamificationBadgesTableTableReferences),
    GamificationBadgesTableData,
    PrefetchHooks Function({bool patientId})> {
  $$GamificationBadgesTableTableTableManager(
      _$AppDatabase db, $GamificationBadgesTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GamificationBadgesTableTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$GamificationBadgesTableTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GamificationBadgesTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> patientId = const Value.absent(),
            Value<String> badgeId = const Value.absent(),
            Value<bool> isEarned = const Value.absent(),
            Value<DateTime?> earnedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GamificationBadgesTableCompanion(
            id: id,
            patientId: patientId,
            badgeId: badgeId,
            isEarned: isEarned,
            earnedAt: earnedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String patientId,
            required String badgeId,
            Value<bool> isEarned = const Value.absent(),
            Value<DateTime?> earnedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GamificationBadgesTableCompanion.insert(
            id: id,
            patientId: patientId,
            badgeId: badgeId,
            isEarned: isEarned,
            earnedAt: earnedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$GamificationBadgesTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (patientId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.patientId,
                    referencedTable: $$GamificationBadgesTableTableReferences
                        ._patientIdTable(db),
                    referencedColumn: $$GamificationBadgesTableTableReferences
                        ._patientIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$GamificationBadgesTableTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $GamificationBadgesTableTable,
        GamificationBadgesTableData,
        $$GamificationBadgesTableTableFilterComposer,
        $$GamificationBadgesTableTableOrderingComposer,
        $$GamificationBadgesTableTableAnnotationComposer,
        $$GamificationBadgesTableTableCreateCompanionBuilder,
        $$GamificationBadgesTableTableUpdateCompanionBuilder,
        (GamificationBadgesTableData, $$GamificationBadgesTableTableReferences),
        GamificationBadgesTableData,
        PrefetchHooks Function({bool patientId})>;
typedef $$NotificationsTableTableCreateCompanionBuilder
    = NotificationsTableCompanion Function({
  required String id,
  required String type,
  required String title,
  required String body,
  Value<bool> isRead,
  Value<DateTime> receivedAt,
  Value<String> dataJson,
  Value<int> rowid,
});
typedef $$NotificationsTableTableUpdateCompanionBuilder
    = NotificationsTableCompanion Function({
  Value<String> id,
  Value<String> type,
  Value<String> title,
  Value<String> body,
  Value<bool> isRead,
  Value<DateTime> receivedAt,
  Value<String> dataJson,
  Value<int> rowid,
});

class $$NotificationsTableTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isRead => $composableBuilder(
      column: $table.isRead, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get receivedAt => $composableBuilder(
      column: $table.receivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dataJson => $composableBuilder(
      column: $table.dataJson, builder: (column) => ColumnFilters(column));
}

class $$NotificationsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isRead => $composableBuilder(
      column: $table.isRead, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get receivedAt => $composableBuilder(
      column: $table.receivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dataJson => $composableBuilder(
      column: $table.dataJson, builder: (column) => ColumnOrderings(column));
}

class $$NotificationsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<DateTime> get receivedAt => $composableBuilder(
      column: $table.receivedAt, builder: (column) => column);

  GeneratedColumn<String> get dataJson =>
      $composableBuilder(column: $table.dataJson, builder: (column) => column);
}

class $$NotificationsTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $NotificationsTableTable,
    NotificationsTableData,
    $$NotificationsTableTableFilterComposer,
    $$NotificationsTableTableOrderingComposer,
    $$NotificationsTableTableAnnotationComposer,
    $$NotificationsTableTableCreateCompanionBuilder,
    $$NotificationsTableTableUpdateCompanionBuilder,
    (
      NotificationsTableData,
      BaseReferences<_$AppDatabase, $NotificationsTableTable,
          NotificationsTableData>
    ),
    NotificationsTableData,
    PrefetchHooks Function()> {
  $$NotificationsTableTableTableManager(
      _$AppDatabase db, $NotificationsTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotificationsTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> body = const Value.absent(),
            Value<bool> isRead = const Value.absent(),
            Value<DateTime> receivedAt = const Value.absent(),
            Value<String> dataJson = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              NotificationsTableCompanion(
            id: id,
            type: type,
            title: title,
            body: body,
            isRead: isRead,
            receivedAt: receivedAt,
            dataJson: dataJson,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String type,
            required String title,
            required String body,
            Value<bool> isRead = const Value.absent(),
            Value<DateTime> receivedAt = const Value.absent(),
            Value<String> dataJson = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              NotificationsTableCompanion.insert(
            id: id,
            type: type,
            title: title,
            body: body,
            isRead: isRead,
            receivedAt: receivedAt,
            dataJson: dataJson,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$NotificationsTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $NotificationsTableTable,
    NotificationsTableData,
    $$NotificationsTableTableFilterComposer,
    $$NotificationsTableTableOrderingComposer,
    $$NotificationsTableTableAnnotationComposer,
    $$NotificationsTableTableCreateCompanionBuilder,
    $$NotificationsTableTableUpdateCompanionBuilder,
    (
      NotificationsTableData,
      BaseReferences<_$AppDatabase, $NotificationsTableTable,
          NotificationsTableData>
    ),
    NotificationsTableData,
    PrefetchHooks Function()>;
typedef $$AdherenceScoresTableTableCreateCompanionBuilder
    = AdherenceScoresTableCompanion Function({
  required String id,
  required String patientId,
  required int riskScore,
  required String riskLevel,
  Value<String> factorsJson,
  Value<DateTime> calculatedAt,
  Value<int> rowid,
});
typedef $$AdherenceScoresTableTableUpdateCompanionBuilder
    = AdherenceScoresTableCompanion Function({
  Value<String> id,
  Value<String> patientId,
  Value<int> riskScore,
  Value<String> riskLevel,
  Value<String> factorsJson,
  Value<DateTime> calculatedAt,
  Value<int> rowid,
});

final class $$AdherenceScoresTableTableReferences extends BaseReferences<
    _$AppDatabase, $AdherenceScoresTableTable, AdherenceScoresTableData> {
  $$AdherenceScoresTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTableTable _patientIdTable(_$AppDatabase db) =>
      db.patientsTable.createAlias($_aliasNameGenerator(
          db.adherenceScoresTable.patientId, db.patientsTable.id));

  $$PatientsTableTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableTableManager($_db, $_db.patientsTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$AdherenceScoresTableTableFilterComposer
    extends Composer<_$AppDatabase, $AdherenceScoresTableTable> {
  $$AdherenceScoresTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get riskScore => $composableBuilder(
      column: $table.riskScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get riskLevel => $composableBuilder(
      column: $table.riskLevel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get factorsJson => $composableBuilder(
      column: $table.factorsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get calculatedAt => $composableBuilder(
      column: $table.calculatedAt, builder: (column) => ColumnFilters(column));

  $$PatientsTableTableFilterComposer get patientId {
    final $$PatientsTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableFilterComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AdherenceScoresTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AdherenceScoresTableTable> {
  $$AdherenceScoresTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get riskScore => $composableBuilder(
      column: $table.riskScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get riskLevel => $composableBuilder(
      column: $table.riskLevel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get factorsJson => $composableBuilder(
      column: $table.factorsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get calculatedAt => $composableBuilder(
      column: $table.calculatedAt,
      builder: (column) => ColumnOrderings(column));

  $$PatientsTableTableOrderingComposer get patientId {
    final $$PatientsTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableOrderingComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AdherenceScoresTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AdherenceScoresTableTable> {
  $$AdherenceScoresTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get riskScore =>
      $composableBuilder(column: $table.riskScore, builder: (column) => column);

  GeneratedColumn<String> get riskLevel =>
      $composableBuilder(column: $table.riskLevel, builder: (column) => column);

  GeneratedColumn<String> get factorsJson => $composableBuilder(
      column: $table.factorsJson, builder: (column) => column);

  GeneratedColumn<DateTime> get calculatedAt => $composableBuilder(
      column: $table.calculatedAt, builder: (column) => column);

  $$PatientsTableTableAnnotationComposer get patientId {
    final $$PatientsTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.patientId,
        referencedTable: $db.patientsTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PatientsTableTableAnnotationComposer(
              $db: $db,
              $table: $db.patientsTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AdherenceScoresTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AdherenceScoresTableTable,
    AdherenceScoresTableData,
    $$AdherenceScoresTableTableFilterComposer,
    $$AdherenceScoresTableTableOrderingComposer,
    $$AdherenceScoresTableTableAnnotationComposer,
    $$AdherenceScoresTableTableCreateCompanionBuilder,
    $$AdherenceScoresTableTableUpdateCompanionBuilder,
    (AdherenceScoresTableData, $$AdherenceScoresTableTableReferences),
    AdherenceScoresTableData,
    PrefetchHooks Function({bool patientId})> {
  $$AdherenceScoresTableTableTableManager(
      _$AppDatabase db, $AdherenceScoresTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AdherenceScoresTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AdherenceScoresTableTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AdherenceScoresTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> patientId = const Value.absent(),
            Value<int> riskScore = const Value.absent(),
            Value<String> riskLevel = const Value.absent(),
            Value<String> factorsJson = const Value.absent(),
            Value<DateTime> calculatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AdherenceScoresTableCompanion(
            id: id,
            patientId: patientId,
            riskScore: riskScore,
            riskLevel: riskLevel,
            factorsJson: factorsJson,
            calculatedAt: calculatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String patientId,
            required int riskScore,
            required String riskLevel,
            Value<String> factorsJson = const Value.absent(),
            Value<DateTime> calculatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AdherenceScoresTableCompanion.insert(
            id: id,
            patientId: patientId,
            riskScore: riskScore,
            riskLevel: riskLevel,
            factorsJson: factorsJson,
            calculatedAt: calculatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$AdherenceScoresTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (patientId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.patientId,
                    referencedTable: $$AdherenceScoresTableTableReferences
                        ._patientIdTable(db),
                    referencedColumn: $$AdherenceScoresTableTableReferences
                        ._patientIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$AdherenceScoresTableTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $AdherenceScoresTableTable,
        AdherenceScoresTableData,
        $$AdherenceScoresTableTableFilterComposer,
        $$AdherenceScoresTableTableOrderingComposer,
        $$AdherenceScoresTableTableAnnotationComposer,
        $$AdherenceScoresTableTableCreateCompanionBuilder,
        $$AdherenceScoresTableTableUpdateCompanionBuilder,
        (AdherenceScoresTableData, $$AdherenceScoresTableTableReferences),
        AdherenceScoresTableData,
        PrefetchHooks Function({bool patientId})>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UsersTableTableTableManager get usersTable =>
      $$UsersTableTableTableManager(_db, _db.usersTable);
  $$PatientsTableTableTableManager get patientsTable =>
      $$PatientsTableTableTableManager(_db, _db.patientsTable);
  $$ClinicalRecordsTableTableTableManager get clinicalRecordsTable =>
      $$ClinicalRecordsTableTableTableManager(_db, _db.clinicalRecordsTable);
  $$AppointmentsTableTableTableManager get appointmentsTable =>
      $$AppointmentsTableTableTableManager(_db, _db.appointmentsTable);
  $$FollowUpMilestonesTableTableTableManager get followUpMilestonesTable =>
      $$FollowUpMilestonesTableTableTableManager(
          _db, _db.followUpMilestonesTable);
  $$PhotoRegistryTableTableTableManager get photoRegistryTable =>
      $$PhotoRegistryTableTableTableManager(_db, _db.photoRegistryTable);
  $$SyncQueueTableTableTableManager get syncQueueTable =>
      $$SyncQueueTableTableTableManager(_db, _db.syncQueueTable);
  $$PhotosTableTableTableManager get photosTable =>
      $$PhotosTableTableTableManager(_db, _db.photosTable);
  $$GamificationEventsTableTableTableManager get gamificationEventsTable =>
      $$GamificationEventsTableTableTableManager(
          _db, _db.gamificationEventsTable);
  $$GamificationBadgesTableTableTableManager get gamificationBadgesTable =>
      $$GamificationBadgesTableTableTableManager(
          _db, _db.gamificationBadgesTable);
  $$NotificationsTableTableTableManager get notificationsTable =>
      $$NotificationsTableTableTableManager(_db, _db.notificationsTable);
  $$AdherenceScoresTableTableTableManager get adherenceScoresTable =>
      $$AdherenceScoresTableTableTableManager(_db, _db.adherenceScoresTable);
}
