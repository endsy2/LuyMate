// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'assistant_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AssistantMessage {

 String get text; String get locale;
/// Create a copy of AssistantMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AssistantMessageCopyWith<AssistantMessage> get copyWith => _$AssistantMessageCopyWithImpl<AssistantMessage>(this as AssistantMessage, _$identity);

  /// Serializes this AssistantMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AssistantMessage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AssistantMessage&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.locale, _this.locale) || other.locale == _this.locale));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AssistantMessage;
  return Object.hash(runtimeType,_this.text,_this.locale);
}

@override
String toString() {
  final _this = this as AssistantMessage;
  return 'AssistantMessage(text: ${_this.text}, locale: ${_this.locale})';
}


}

/// @nodoc
abstract mixin class $AssistantMessageCopyWith<$Res>  {
  factory $AssistantMessageCopyWith(AssistantMessage value, $Res Function(AssistantMessage) _then) = _$AssistantMessageCopyWithImpl;
@useResult
$Res call({
 String text, String locale
});




}
/// @nodoc
class _$AssistantMessageCopyWithImpl<$Res>
    implements $AssistantMessageCopyWith<$Res> {
  _$AssistantMessageCopyWithImpl(this._self, this._then);

  final AssistantMessage _self;
  final $Res Function(AssistantMessage) _then;

/// Create a copy of AssistantMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? locale = null,}) {
  return _then(AssistantMessage(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [AssistantMessage].
extension AssistantMessagePatterns on AssistantMessage {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AssistantMessage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AssistantMessage() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AssistantMessage value)  $default,){
final _that = this;
switch (_that) {
case _AssistantMessage():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AssistantMessage value)?  $default,){
final _that = this;
switch (_that) {
case _AssistantMessage() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text,  String locale)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AssistantMessage() when $default != null:
return $default(_that.text,_that.locale);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text,  String locale)  $default,) {final _that = this;
switch (_that) {
case _AssistantMessage():
return $default(_that.text,_that.locale);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text,  String locale)?  $default,) {final _that = this;
switch (_that) {
case _AssistantMessage() when $default != null:
return $default(_that.text,_that.locale);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AssistantMessage implements AssistantMessage {
  const _AssistantMessage({required this.text, required this.locale});
  factory _AssistantMessage.fromJson(Map<String, dynamic> json) => _$AssistantMessageFromJson(json);

@override final  String text;
@override final  String locale;

/// Create a copy of AssistantMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AssistantMessageCopyWith<_AssistantMessage> get copyWith => __$AssistantMessageCopyWithImpl<_AssistantMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AssistantMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AssistantMessage&&(identical(other.text, text) || other.text == text)&&(identical(other.locale, locale) || other.locale == locale));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text,locale);
}

@override
String toString() {
    return 'AssistantMessage(text: $text, locale: $locale)';
}


}

/// @nodoc
abstract mixin class _$AssistantMessageCopyWith<$Res> implements $AssistantMessageCopyWith<$Res> {
  factory _$AssistantMessageCopyWith(_AssistantMessage value, $Res Function(_AssistantMessage) _then) = __$AssistantMessageCopyWithImpl;
@override @useResult
$Res call({
 String text, String locale
});




}
/// @nodoc
class __$AssistantMessageCopyWithImpl<$Res>
    implements _$AssistantMessageCopyWith<$Res> {
  __$AssistantMessageCopyWithImpl(this._self, this._then);

  final _AssistantMessage _self;
  final $Res Function(_AssistantMessage) _then;

/// Create a copy of AssistantMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? locale = null,}) {
  return _then(_AssistantMessage(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$AudioPayload {

 String get mimeType; String get base64; int? get durationMs;
/// Create a copy of AudioPayload
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AudioPayloadCopyWith<AudioPayload> get copyWith => _$AudioPayloadCopyWithImpl<AudioPayload>(this as AudioPayload, _$identity);

  /// Serializes this AudioPayload to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AudioPayload;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AudioPayload&&(identical(other.mimeType, _this.mimeType) || other.mimeType == _this.mimeType)&&(identical(other.base64, _this.base64) || other.base64 == _this.base64)&&(identical(other.durationMs, _this.durationMs) || other.durationMs == _this.durationMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AudioPayload;
  return Object.hash(runtimeType,_this.mimeType,_this.base64,_this.durationMs);
}

@override
String toString() {
  final _this = this as AudioPayload;
  return 'AudioPayload(mimeType: ${_this.mimeType}, base64: ${_this.base64}, durationMs: ${_this.durationMs})';
}


}

/// @nodoc
abstract mixin class $AudioPayloadCopyWith<$Res>  {
  factory $AudioPayloadCopyWith(AudioPayload value, $Res Function(AudioPayload) _then) = _$AudioPayloadCopyWithImpl;
@useResult
$Res call({
 String mimeType, String base64, int? durationMs
});




}
/// @nodoc
class _$AudioPayloadCopyWithImpl<$Res>
    implements $AudioPayloadCopyWith<$Res> {
  _$AudioPayloadCopyWithImpl(this._self, this._then);

  final AudioPayload _self;
  final $Res Function(AudioPayload) _then;

/// Create a copy of AudioPayload
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mimeType = null,Object? base64 = null,Object? durationMs = freezed,}) {
  return _then(AudioPayload(
mimeType: null == mimeType ? _self.mimeType : mimeType // ignore: cast_nullable_to_non_nullable
as String,base64: null == base64 ? _self.base64 : base64 // ignore: cast_nullable_to_non_nullable
as String,durationMs: freezed == durationMs ? _self.durationMs : durationMs // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [AudioPayload].
extension AudioPayloadPatterns on AudioPayload {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AudioPayload value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AudioPayload() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AudioPayload value)  $default,){
final _that = this;
switch (_that) {
case _AudioPayload():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AudioPayload value)?  $default,){
final _that = this;
switch (_that) {
case _AudioPayload() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String mimeType,  String base64,  int? durationMs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AudioPayload() when $default != null:
return $default(_that.mimeType,_that.base64,_that.durationMs);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String mimeType,  String base64,  int? durationMs)  $default,) {final _that = this;
switch (_that) {
case _AudioPayload():
return $default(_that.mimeType,_that.base64,_that.durationMs);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String mimeType,  String base64,  int? durationMs)?  $default,) {final _that = this;
switch (_that) {
case _AudioPayload() when $default != null:
return $default(_that.mimeType,_that.base64,_that.durationMs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AudioPayload implements AudioPayload {
  const _AudioPayload({required this.mimeType, required this.base64, this.durationMs});
  factory _AudioPayload.fromJson(Map<String, dynamic> json) => _$AudioPayloadFromJson(json);

@override final  String mimeType;
@override final  String base64;
@override final  int? durationMs;

/// Create a copy of AudioPayload
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AudioPayloadCopyWith<_AudioPayload> get copyWith => __$AudioPayloadCopyWithImpl<_AudioPayload>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AudioPayloadToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AudioPayload&&(identical(other.mimeType, mimeType) || other.mimeType == mimeType)&&(identical(other.base64, base64) || other.base64 == base64)&&(identical(other.durationMs, durationMs) || other.durationMs == durationMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mimeType,base64,durationMs);
}

@override
String toString() {
    return 'AudioPayload(mimeType: $mimeType, base64: $base64, durationMs: $durationMs)';
}


}

/// @nodoc
abstract mixin class _$AudioPayloadCopyWith<$Res> implements $AudioPayloadCopyWith<$Res> {
  factory _$AudioPayloadCopyWith(_AudioPayload value, $Res Function(_AudioPayload) _then) = __$AudioPayloadCopyWithImpl;
@override @useResult
$Res call({
 String mimeType, String base64, int? durationMs
});




}
/// @nodoc
class __$AudioPayloadCopyWithImpl<$Res>
    implements _$AudioPayloadCopyWith<$Res> {
  __$AudioPayloadCopyWithImpl(this._self, this._then);

  final _AudioPayload _self;
  final $Res Function(_AudioPayload) _then;

/// Create a copy of AudioPayload
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mimeType = null,Object? base64 = null,Object? durationMs = freezed,}) {
  return _then(_AudioPayload(
mimeType: null == mimeType ? _self.mimeType : mimeType // ignore: cast_nullable_to_non_nullable
as String,base64: null == base64 ? _self.base64 : base64 // ignore: cast_nullable_to_non_nullable
as String,durationMs: freezed == durationMs ? _self.durationMs : durationMs // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$DraftTransaction {

 TransactionType get type; int get amountMinor; String get currency; String get categoryKey; String get walletId; String get localDate; String? get note; String? get amountSource;
/// Create a copy of DraftTransaction
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DraftTransactionCopyWith<DraftTransaction> get copyWith => _$DraftTransactionCopyWithImpl<DraftTransaction>(this as DraftTransaction, _$identity);

  /// Serializes this DraftTransaction to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DraftTransaction;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DraftTransaction&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.categoryKey, _this.categoryKey) || other.categoryKey == _this.categoryKey)&&(identical(other.walletId, _this.walletId) || other.walletId == _this.walletId)&&(identical(other.localDate, _this.localDate) || other.localDate == _this.localDate)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.amountSource, _this.amountSource) || other.amountSource == _this.amountSource));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DraftTransaction;
  return Object.hash(runtimeType,_this.type,_this.amountMinor,_this.currency,_this.categoryKey,_this.walletId,_this.localDate,_this.note,_this.amountSource);
}

@override
String toString() {
  final _this = this as DraftTransaction;
  return 'DraftTransaction(type: ${_this.type}, amountMinor: ${_this.amountMinor}, currency: ${_this.currency}, categoryKey: ${_this.categoryKey}, walletId: ${_this.walletId}, localDate: ${_this.localDate}, note: ${_this.note}, amountSource: ${_this.amountSource})';
}


}

/// @nodoc
abstract mixin class $DraftTransactionCopyWith<$Res>  {
  factory $DraftTransactionCopyWith(DraftTransaction value, $Res Function(DraftTransaction) _then) = _$DraftTransactionCopyWithImpl;
@useResult
$Res call({
 TransactionType type, int amountMinor, String currency, String categoryKey, String walletId, String localDate, String? note, String? amountSource
});




}
/// @nodoc
class _$DraftTransactionCopyWithImpl<$Res>
    implements $DraftTransactionCopyWith<$Res> {
  _$DraftTransactionCopyWithImpl(this._self, this._then);

  final DraftTransaction _self;
  final $Res Function(DraftTransaction) _then;

/// Create a copy of DraftTransaction
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? amountMinor = null,Object? currency = null,Object? categoryKey = null,Object? walletId = null,Object? localDate = null,Object? note = freezed,Object? amountSource = freezed,}) {
  return _then(DraftTransaction(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,categoryKey: null == categoryKey ? _self.categoryKey : categoryKey // ignore: cast_nullable_to_non_nullable
as String,walletId: null == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String,localDate: null == localDate ? _self.localDate : localDate // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,amountSource: freezed == amountSource ? _self.amountSource : amountSource // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DraftTransaction].
extension DraftTransactionPatterns on DraftTransaction {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DraftTransaction value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DraftTransaction() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DraftTransaction value)  $default,){
final _that = this;
switch (_that) {
case _DraftTransaction():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DraftTransaction value)?  $default,){
final _that = this;
switch (_that) {
case _DraftTransaction() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TransactionType type,  int amountMinor,  String currency,  String categoryKey,  String walletId,  String localDate,  String? note,  String? amountSource)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DraftTransaction() when $default != null:
return $default(_that.type,_that.amountMinor,_that.currency,_that.categoryKey,_that.walletId,_that.localDate,_that.note,_that.amountSource);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TransactionType type,  int amountMinor,  String currency,  String categoryKey,  String walletId,  String localDate,  String? note,  String? amountSource)  $default,) {final _that = this;
switch (_that) {
case _DraftTransaction():
return $default(_that.type,_that.amountMinor,_that.currency,_that.categoryKey,_that.walletId,_that.localDate,_that.note,_that.amountSource);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TransactionType type,  int amountMinor,  String currency,  String categoryKey,  String walletId,  String localDate,  String? note,  String? amountSource)?  $default,) {final _that = this;
switch (_that) {
case _DraftTransaction() when $default != null:
return $default(_that.type,_that.amountMinor,_that.currency,_that.categoryKey,_that.walletId,_that.localDate,_that.note,_that.amountSource);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DraftTransaction extends DraftTransaction {
  const _DraftTransaction({required this.type, required this.amountMinor, required this.currency, required this.categoryKey, required this.walletId, required this.localDate, this.note, this.amountSource}): super._();
  factory _DraftTransaction.fromJson(Map<String, dynamic> json) => _$DraftTransactionFromJson(json);

@override final  TransactionType type;
@override final  int amountMinor;
@override final  String currency;
@override final  String categoryKey;
@override final  String walletId;
@override final  String localDate;
@override final  String? note;
@override final  String? amountSource;

/// Create a copy of DraftTransaction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DraftTransactionCopyWith<_DraftTransaction> get copyWith => __$DraftTransactionCopyWithImpl<_DraftTransaction>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DraftTransactionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DraftTransaction&&(identical(other.type, type) || other.type == type)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.categoryKey, categoryKey) || other.categoryKey == categoryKey)&&(identical(other.walletId, walletId) || other.walletId == walletId)&&(identical(other.localDate, localDate) || other.localDate == localDate)&&(identical(other.note, note) || other.note == note)&&(identical(other.amountSource, amountSource) || other.amountSource == amountSource));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,amountMinor,currency,categoryKey,walletId,localDate,note,amountSource);
}

@override
String toString() {
    return 'DraftTransaction(type: $type, amountMinor: $amountMinor, currency: $currency, categoryKey: $categoryKey, walletId: $walletId, localDate: $localDate, note: $note, amountSource: $amountSource)';
}


}

/// @nodoc
abstract mixin class _$DraftTransactionCopyWith<$Res> implements $DraftTransactionCopyWith<$Res> {
  factory _$DraftTransactionCopyWith(_DraftTransaction value, $Res Function(_DraftTransaction) _then) = __$DraftTransactionCopyWithImpl;
@override @useResult
$Res call({
 TransactionType type, int amountMinor, String currency, String categoryKey, String walletId, String localDate, String? note, String? amountSource
});




}
/// @nodoc
class __$DraftTransactionCopyWithImpl<$Res>
    implements _$DraftTransactionCopyWith<$Res> {
  __$DraftTransactionCopyWithImpl(this._self, this._then);

  final _DraftTransaction _self;
  final $Res Function(_DraftTransaction) _then;

/// Create a copy of DraftTransaction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? amountMinor = null,Object? currency = null,Object? categoryKey = null,Object? walletId = null,Object? localDate = null,Object? note = freezed,Object? amountSource = freezed,}) {
  return _then(_DraftTransaction(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,categoryKey: null == categoryKey ? _self.categoryKey : categoryKey // ignore: cast_nullable_to_non_nullable
as String,walletId: null == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String,localDate: null == localDate ? _self.localDate : localDate // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,amountSource: freezed == amountSource ? _self.amountSource : amountSource // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$DraftTransfer {

 String get fromWalletId; String get toWalletId; String? get fromWalletName; String? get toWalletName; int get amountMinor; String get currency; String get localDate; String? get note;
/// Create a copy of DraftTransfer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DraftTransferCopyWith<DraftTransfer> get copyWith => _$DraftTransferCopyWithImpl<DraftTransfer>(this as DraftTransfer, _$identity);

  /// Serializes this DraftTransfer to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DraftTransfer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DraftTransfer&&(identical(other.fromWalletId, _this.fromWalletId) || other.fromWalletId == _this.fromWalletId)&&(identical(other.toWalletId, _this.toWalletId) || other.toWalletId == _this.toWalletId)&&(identical(other.fromWalletName, _this.fromWalletName) || other.fromWalletName == _this.fromWalletName)&&(identical(other.toWalletName, _this.toWalletName) || other.toWalletName == _this.toWalletName)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.localDate, _this.localDate) || other.localDate == _this.localDate)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DraftTransfer;
  return Object.hash(runtimeType,_this.fromWalletId,_this.toWalletId,_this.fromWalletName,_this.toWalletName,_this.amountMinor,_this.currency,_this.localDate,_this.note);
}

@override
String toString() {
  final _this = this as DraftTransfer;
  return 'DraftTransfer(fromWalletId: ${_this.fromWalletId}, toWalletId: ${_this.toWalletId}, fromWalletName: ${_this.fromWalletName}, toWalletName: ${_this.toWalletName}, amountMinor: ${_this.amountMinor}, currency: ${_this.currency}, localDate: ${_this.localDate}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $DraftTransferCopyWith<$Res>  {
  factory $DraftTransferCopyWith(DraftTransfer value, $Res Function(DraftTransfer) _then) = _$DraftTransferCopyWithImpl;
@useResult
$Res call({
 String fromWalletId, String toWalletId, String? fromWalletName, String? toWalletName, int amountMinor, String currency, String localDate, String? note
});




}
/// @nodoc
class _$DraftTransferCopyWithImpl<$Res>
    implements $DraftTransferCopyWith<$Res> {
  _$DraftTransferCopyWithImpl(this._self, this._then);

  final DraftTransfer _self;
  final $Res Function(DraftTransfer) _then;

/// Create a copy of DraftTransfer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fromWalletId = null,Object? toWalletId = null,Object? fromWalletName = freezed,Object? toWalletName = freezed,Object? amountMinor = null,Object? currency = null,Object? localDate = null,Object? note = freezed,}) {
  return _then(DraftTransfer(
fromWalletId: null == fromWalletId ? _self.fromWalletId : fromWalletId // ignore: cast_nullable_to_non_nullable
as String,toWalletId: null == toWalletId ? _self.toWalletId : toWalletId // ignore: cast_nullable_to_non_nullable
as String,fromWalletName: freezed == fromWalletName ? _self.fromWalletName : fromWalletName // ignore: cast_nullable_to_non_nullable
as String?,toWalletName: freezed == toWalletName ? _self.toWalletName : toWalletName // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,localDate: null == localDate ? _self.localDate : localDate // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DraftTransfer].
extension DraftTransferPatterns on DraftTransfer {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DraftTransfer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DraftTransfer() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DraftTransfer value)  $default,){
final _that = this;
switch (_that) {
case _DraftTransfer():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DraftTransfer value)?  $default,){
final _that = this;
switch (_that) {
case _DraftTransfer() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String fromWalletId,  String toWalletId,  String? fromWalletName,  String? toWalletName,  int amountMinor,  String currency,  String localDate,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DraftTransfer() when $default != null:
return $default(_that.fromWalletId,_that.toWalletId,_that.fromWalletName,_that.toWalletName,_that.amountMinor,_that.currency,_that.localDate,_that.note);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String fromWalletId,  String toWalletId,  String? fromWalletName,  String? toWalletName,  int amountMinor,  String currency,  String localDate,  String? note)  $default,) {final _that = this;
switch (_that) {
case _DraftTransfer():
return $default(_that.fromWalletId,_that.toWalletId,_that.fromWalletName,_that.toWalletName,_that.amountMinor,_that.currency,_that.localDate,_that.note);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String fromWalletId,  String toWalletId,  String? fromWalletName,  String? toWalletName,  int amountMinor,  String currency,  String localDate,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _DraftTransfer() when $default != null:
return $default(_that.fromWalletId,_that.toWalletId,_that.fromWalletName,_that.toWalletName,_that.amountMinor,_that.currency,_that.localDate,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DraftTransfer extends DraftTransfer {
  const _DraftTransfer({required this.fromWalletId, required this.toWalletId, this.fromWalletName, this.toWalletName, required this.amountMinor, required this.currency, required this.localDate, this.note}): super._();
  factory _DraftTransfer.fromJson(Map<String, dynamic> json) => _$DraftTransferFromJson(json);

@override final  String fromWalletId;
@override final  String toWalletId;
@override final  String? fromWalletName;
@override final  String? toWalletName;
@override final  int amountMinor;
@override final  String currency;
@override final  String localDate;
@override final  String? note;

/// Create a copy of DraftTransfer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DraftTransferCopyWith<_DraftTransfer> get copyWith => __$DraftTransferCopyWithImpl<_DraftTransfer>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DraftTransferToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DraftTransfer&&(identical(other.fromWalletId, fromWalletId) || other.fromWalletId == fromWalletId)&&(identical(other.toWalletId, toWalletId) || other.toWalletId == toWalletId)&&(identical(other.fromWalletName, fromWalletName) || other.fromWalletName == fromWalletName)&&(identical(other.toWalletName, toWalletName) || other.toWalletName == toWalletName)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.localDate, localDate) || other.localDate == localDate)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,fromWalletId,toWalletId,fromWalletName,toWalletName,amountMinor,currency,localDate,note);
}

@override
String toString() {
    return 'DraftTransfer(fromWalletId: $fromWalletId, toWalletId: $toWalletId, fromWalletName: $fromWalletName, toWalletName: $toWalletName, amountMinor: $amountMinor, currency: $currency, localDate: $localDate, note: $note)';
}


}

/// @nodoc
abstract mixin class _$DraftTransferCopyWith<$Res> implements $DraftTransferCopyWith<$Res> {
  factory _$DraftTransferCopyWith(_DraftTransfer value, $Res Function(_DraftTransfer) _then) = __$DraftTransferCopyWithImpl;
@override @useResult
$Res call({
 String fromWalletId, String toWalletId, String? fromWalletName, String? toWalletName, int amountMinor, String currency, String localDate, String? note
});




}
/// @nodoc
class __$DraftTransferCopyWithImpl<$Res>
    implements _$DraftTransferCopyWith<$Res> {
  __$DraftTransferCopyWithImpl(this._self, this._then);

  final _DraftTransfer _self;
  final $Res Function(_DraftTransfer) _then;

/// Create a copy of DraftTransfer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fromWalletId = null,Object? toWalletId = null,Object? fromWalletName = freezed,Object? toWalletName = freezed,Object? amountMinor = null,Object? currency = null,Object? localDate = null,Object? note = freezed,}) {
  return _then(_DraftTransfer(
fromWalletId: null == fromWalletId ? _self.fromWalletId : fromWalletId // ignore: cast_nullable_to_non_nullable
as String,toWalletId: null == toWalletId ? _self.toWalletId : toWalletId // ignore: cast_nullable_to_non_nullable
as String,fromWalletName: freezed == fromWalletName ? _self.fromWalletName : fromWalletName // ignore: cast_nullable_to_non_nullable
as String?,toWalletName: freezed == toWalletName ? _self.toWalletName : toWalletName // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,localDate: null == localDate ? _self.localDate : localDate // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$DraftTarget {

 String get id; TransactionType get type; int get amountMinor; String get currency; String get categoryKey; String get walletId; String get localDate; String? get note;
/// Create a copy of DraftTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DraftTargetCopyWith<DraftTarget> get copyWith => _$DraftTargetCopyWithImpl<DraftTarget>(this as DraftTarget, _$identity);

  /// Serializes this DraftTarget to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DraftTarget;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DraftTarget&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.categoryKey, _this.categoryKey) || other.categoryKey == _this.categoryKey)&&(identical(other.walletId, _this.walletId) || other.walletId == _this.walletId)&&(identical(other.localDate, _this.localDate) || other.localDate == _this.localDate)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DraftTarget;
  return Object.hash(runtimeType,_this.id,_this.type,_this.amountMinor,_this.currency,_this.categoryKey,_this.walletId,_this.localDate,_this.note);
}

@override
String toString() {
  final _this = this as DraftTarget;
  return 'DraftTarget(id: ${_this.id}, type: ${_this.type}, amountMinor: ${_this.amountMinor}, currency: ${_this.currency}, categoryKey: ${_this.categoryKey}, walletId: ${_this.walletId}, localDate: ${_this.localDate}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $DraftTargetCopyWith<$Res>  {
  factory $DraftTargetCopyWith(DraftTarget value, $Res Function(DraftTarget) _then) = _$DraftTargetCopyWithImpl;
@useResult
$Res call({
 String id, TransactionType type, int amountMinor, String currency, String categoryKey, String walletId, String localDate, String? note
});




}
/// @nodoc
class _$DraftTargetCopyWithImpl<$Res>
    implements $DraftTargetCopyWith<$Res> {
  _$DraftTargetCopyWithImpl(this._self, this._then);

  final DraftTarget _self;
  final $Res Function(DraftTarget) _then;

/// Create a copy of DraftTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? amountMinor = null,Object? currency = null,Object? categoryKey = null,Object? walletId = null,Object? localDate = null,Object? note = freezed,}) {
  return _then(DraftTarget(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,categoryKey: null == categoryKey ? _self.categoryKey : categoryKey // ignore: cast_nullable_to_non_nullable
as String,walletId: null == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String,localDate: null == localDate ? _self.localDate : localDate // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DraftTarget].
extension DraftTargetPatterns on DraftTarget {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DraftTarget value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DraftTarget() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DraftTarget value)  $default,){
final _that = this;
switch (_that) {
case _DraftTarget():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DraftTarget value)?  $default,){
final _that = this;
switch (_that) {
case _DraftTarget() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  TransactionType type,  int amountMinor,  String currency,  String categoryKey,  String walletId,  String localDate,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DraftTarget() when $default != null:
return $default(_that.id,_that.type,_that.amountMinor,_that.currency,_that.categoryKey,_that.walletId,_that.localDate,_that.note);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  TransactionType type,  int amountMinor,  String currency,  String categoryKey,  String walletId,  String localDate,  String? note)  $default,) {final _that = this;
switch (_that) {
case _DraftTarget():
return $default(_that.id,_that.type,_that.amountMinor,_that.currency,_that.categoryKey,_that.walletId,_that.localDate,_that.note);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  TransactionType type,  int amountMinor,  String currency,  String categoryKey,  String walletId,  String localDate,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _DraftTarget() when $default != null:
return $default(_that.id,_that.type,_that.amountMinor,_that.currency,_that.categoryKey,_that.walletId,_that.localDate,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DraftTarget extends DraftTarget {
  const _DraftTarget({required this.id, required this.type, required this.amountMinor, required this.currency, required this.categoryKey, required this.walletId, required this.localDate, this.note}): super._();
  factory _DraftTarget.fromJson(Map<String, dynamic> json) => _$DraftTargetFromJson(json);

@override final  String id;
@override final  TransactionType type;
@override final  int amountMinor;
@override final  String currency;
@override final  String categoryKey;
@override final  String walletId;
@override final  String localDate;
@override final  String? note;

/// Create a copy of DraftTarget
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DraftTargetCopyWith<_DraftTarget> get copyWith => __$DraftTargetCopyWithImpl<_DraftTarget>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DraftTargetToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DraftTarget&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.categoryKey, categoryKey) || other.categoryKey == categoryKey)&&(identical(other.walletId, walletId) || other.walletId == walletId)&&(identical(other.localDate, localDate) || other.localDate == localDate)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,type,amountMinor,currency,categoryKey,walletId,localDate,note);
}

@override
String toString() {
    return 'DraftTarget(id: $id, type: $type, amountMinor: $amountMinor, currency: $currency, categoryKey: $categoryKey, walletId: $walletId, localDate: $localDate, note: $note)';
}


}

/// @nodoc
abstract mixin class _$DraftTargetCopyWith<$Res> implements $DraftTargetCopyWith<$Res> {
  factory _$DraftTargetCopyWith(_DraftTarget value, $Res Function(_DraftTarget) _then) = __$DraftTargetCopyWithImpl;
@override @useResult
$Res call({
 String id, TransactionType type, int amountMinor, String currency, String categoryKey, String walletId, String localDate, String? note
});




}
/// @nodoc
class __$DraftTargetCopyWithImpl<$Res>
    implements _$DraftTargetCopyWith<$Res> {
  __$DraftTargetCopyWithImpl(this._self, this._then);

  final _DraftTarget _self;
  final $Res Function(_DraftTarget) _then;

/// Create a copy of DraftTarget
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? amountMinor = null,Object? currency = null,Object? categoryKey = null,Object? walletId = null,Object? localDate = null,Object? note = freezed,}) {
  return _then(_DraftTarget(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,categoryKey: null == categoryKey ? _self.categoryKey : categoryKey // ignore: cast_nullable_to_non_nullable
as String,walletId: null == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String,localDate: null == localDate ? _self.localDate : localDate // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Draft {

 String get id; int get expiresAt; DraftKind get kind; List<DraftTransaction> get transactions; DraftTransfer? get transfer; DraftTarget? get target;
/// Create a copy of Draft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DraftCopyWith<Draft> get copyWith => _$DraftCopyWithImpl<Draft>(this as Draft, _$identity);

  /// Serializes this Draft to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Draft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Draft&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&const DeepCollectionEquality().equals(other.transactions, _this.transactions)&&(identical(other.transfer, _this.transfer) || other.transfer == _this.transfer)&&(identical(other.target, _this.target) || other.target == _this.target));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Draft;
  return Object.hash(runtimeType,_this.id,_this.expiresAt,_this.kind,const DeepCollectionEquality().hash(_this.transactions),_this.transfer,_this.target);
}

@override
String toString() {
  final _this = this as Draft;
  return 'Draft(id: ${_this.id}, expiresAt: ${_this.expiresAt}, kind: ${_this.kind}, transactions: ${_this.transactions}, transfer: ${_this.transfer}, target: ${_this.target})';
}


}

/// @nodoc
abstract mixin class $DraftCopyWith<$Res>  {
  factory $DraftCopyWith(Draft value, $Res Function(Draft) _then) = _$DraftCopyWithImpl;
@useResult
$Res call({
 String id, int expiresAt, DraftKind kind, List<DraftTransaction> transactions, DraftTransfer? transfer, DraftTarget? target
});


$DraftTransferCopyWith<$Res>? get transfer;$DraftTargetCopyWith<$Res>? get target;

}
/// @nodoc
class _$DraftCopyWithImpl<$Res>
    implements $DraftCopyWith<$Res> {
  _$DraftCopyWithImpl(this._self, this._then);

  final Draft _self;
  final $Res Function(Draft) _then;

/// Create a copy of Draft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? expiresAt = null,Object? kind = null,Object? transactions = null,Object? transfer = freezed,Object? target = freezed,}) {
  return _then(Draft(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as DraftKind,transactions: null == transactions ? _self.transactions : transactions // ignore: cast_nullable_to_non_nullable
as List<DraftTransaction>,transfer: freezed == transfer ? _self.transfer : transfer // ignore: cast_nullable_to_non_nullable
as DraftTransfer?,target: freezed == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as DraftTarget?,
  ));
}
/// Create a copy of Draft
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DraftTransferCopyWith<$Res>? get transfer {
    if (_self.transfer == null) {
    return null;
  }

  return $DraftTransferCopyWith<$Res>(_self.transfer!, (value) {
    return _then(_self.copyWith(transfer: value));
  });
}/// Create a copy of Draft
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DraftTargetCopyWith<$Res>? get target {
    if (_self.target == null) {
    return null;
  }

  return $DraftTargetCopyWith<$Res>(_self.target!, (value) {
    return _then(_self.copyWith(target: value));
  });
}
}


/// Adds pattern-matching-related methods to [Draft].
extension DraftPatterns on Draft {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Draft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Draft() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Draft value)  $default,){
final _that = this;
switch (_that) {
case _Draft():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Draft value)?  $default,){
final _that = this;
switch (_that) {
case _Draft() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  int expiresAt,  DraftKind kind,  List<DraftTransaction> transactions,  DraftTransfer? transfer,  DraftTarget? target)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Draft() when $default != null:
return $default(_that.id,_that.expiresAt,_that.kind,_that.transactions,_that.transfer,_that.target);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  int expiresAt,  DraftKind kind,  List<DraftTransaction> transactions,  DraftTransfer? transfer,  DraftTarget? target)  $default,) {final _that = this;
switch (_that) {
case _Draft():
return $default(_that.id,_that.expiresAt,_that.kind,_that.transactions,_that.transfer,_that.target);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  int expiresAt,  DraftKind kind,  List<DraftTransaction> transactions,  DraftTransfer? transfer,  DraftTarget? target)?  $default,) {final _that = this;
switch (_that) {
case _Draft() when $default != null:
return $default(_that.id,_that.expiresAt,_that.kind,_that.transactions,_that.transfer,_that.target);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Draft implements Draft {
  const _Draft({required this.id, required this.expiresAt, this.kind = DraftKind.transactions,  List<DraftTransaction> transactions = const <DraftTransaction>[], this.transfer, this.target}): _transactions = transactions;
  factory _Draft.fromJson(Map<String, dynamic> json) => _$DraftFromJson(json);

@override final  String id;
@override final  int expiresAt;
@override@JsonKey() final  DraftKind kind;
 final  List<DraftTransaction> _transactions;
@override@JsonKey() List<DraftTransaction> get transactions {
  if (_transactions is EqualUnmodifiableListView) return _transactions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_transactions);
}

@override final  DraftTransfer? transfer;
@override final  DraftTarget? target;

/// Create a copy of Draft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DraftCopyWith<_Draft> get copyWith => __$DraftCopyWithImpl<_Draft>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DraftToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Draft&&(identical(other.id, id) || other.id == id)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.kind, kind) || other.kind == kind)&&const DeepCollectionEquality().equals(other.transactions, _transactions)&&(identical(other.transfer, transfer) || other.transfer == transfer)&&(identical(other.target, target) || other.target == target));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,expiresAt,kind,const DeepCollectionEquality().hash(_transactions),transfer,target);
}

@override
String toString() {
    return 'Draft(id: $id, expiresAt: $expiresAt, kind: $kind, transactions: $transactions, transfer: $transfer, target: $target)';
}


}

/// @nodoc
abstract mixin class _$DraftCopyWith<$Res> implements $DraftCopyWith<$Res> {
  factory _$DraftCopyWith(_Draft value, $Res Function(_Draft) _then) = __$DraftCopyWithImpl;
@override @useResult
$Res call({
 String id, int expiresAt, DraftKind kind, List<DraftTransaction> transactions, DraftTransfer? transfer, DraftTarget? target
});


@override $DraftTransferCopyWith<$Res>? get transfer;@override $DraftTargetCopyWith<$Res>? get target;

}
/// @nodoc
class __$DraftCopyWithImpl<$Res>
    implements _$DraftCopyWith<$Res> {
  __$DraftCopyWithImpl(this._self, this._then);

  final _Draft _self;
  final $Res Function(_Draft) _then;

/// Create a copy of Draft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? expiresAt = null,Object? kind = null,Object? transactions = null,Object? transfer = freezed,Object? target = freezed,}) {
  return _then(_Draft(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as DraftKind,transactions: null == transactions ? _self._transactions : transactions // ignore: cast_nullable_to_non_nullable
as List<DraftTransaction>,transfer: freezed == transfer ? _self.transfer : transfer // ignore: cast_nullable_to_non_nullable
as DraftTransfer?,target: freezed == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as DraftTarget?,
  ));
}

/// Create a copy of Draft
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DraftTransferCopyWith<$Res>? get transfer {
    if (_self.transfer == null) {
    return null;
  }

  return $DraftTransferCopyWith<$Res>(_self.transfer!, (value) {
    return _then(_self.copyWith(transfer: value));
  });
}/// Create a copy of Draft
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DraftTargetCopyWith<$Res>? get target {
    if (_self.target == null) {
    return null;
  }

  return $DraftTargetCopyWith<$Res>(_self.target!, (value) {
    return _then(_self.copyWith(target: value));
  });
}
}


/// @nodoc
mixin _$Clarification {

 List<String> get reasons;
/// Create a copy of Clarification
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClarificationCopyWith<Clarification> get copyWith => _$ClarificationCopyWithImpl<Clarification>(this as Clarification, _$identity);

  /// Serializes this Clarification to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Clarification;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Clarification&&const DeepCollectionEquality().equals(other.reasons, _this.reasons));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Clarification;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.reasons));
}

@override
String toString() {
  final _this = this as Clarification;
  return 'Clarification(reasons: ${_this.reasons})';
}


}

/// @nodoc
abstract mixin class $ClarificationCopyWith<$Res>  {
  factory $ClarificationCopyWith(Clarification value, $Res Function(Clarification) _then) = _$ClarificationCopyWithImpl;
@useResult
$Res call({
 List<String> reasons
});




}
/// @nodoc
class _$ClarificationCopyWithImpl<$Res>
    implements $ClarificationCopyWith<$Res> {
  _$ClarificationCopyWithImpl(this._self, this._then);

  final Clarification _self;
  final $Res Function(Clarification) _then;

/// Create a copy of Clarification
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? reasons = null,}) {
  return _then(Clarification(
reasons: null == reasons ? _self.reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [Clarification].
extension ClarificationPatterns on Clarification {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Clarification value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Clarification() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Clarification value)  $default,){
final _that = this;
switch (_that) {
case _Clarification():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Clarification value)?  $default,){
final _that = this;
switch (_that) {
case _Clarification() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<String> reasons)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Clarification() when $default != null:
return $default(_that.reasons);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<String> reasons)  $default,) {final _that = this;
switch (_that) {
case _Clarification():
return $default(_that.reasons);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<String> reasons)?  $default,) {final _that = this;
switch (_that) {
case _Clarification() when $default != null:
return $default(_that.reasons);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Clarification implements Clarification {
  const _Clarification({required  List<String> reasons}): _reasons = reasons;
  factory _Clarification.fromJson(Map<String, dynamic> json) => _$ClarificationFromJson(json);

 final  List<String> _reasons;
@override List<String> get reasons {
  if (_reasons is EqualUnmodifiableListView) return _reasons;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reasons);
}


/// Create a copy of Clarification
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClarificationCopyWith<_Clarification> get copyWith => __$ClarificationCopyWithImpl<_Clarification>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ClarificationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Clarification&&const DeepCollectionEquality().equals(other.reasons, _reasons));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_reasons));
}

@override
String toString() {
    return 'Clarification(reasons: $reasons)';
}


}

/// @nodoc
abstract mixin class _$ClarificationCopyWith<$Res> implements $ClarificationCopyWith<$Res> {
  factory _$ClarificationCopyWith(_Clarification value, $Res Function(_Clarification) _then) = __$ClarificationCopyWithImpl;
@override @useResult
$Res call({
 List<String> reasons
});




}
/// @nodoc
class __$ClarificationCopyWithImpl<$Res>
    implements _$ClarificationCopyWith<$Res> {
  __$ClarificationCopyWithImpl(this._self, this._then);

  final _Clarification _self;
  final $Res Function(_Clarification) _then;

/// Create a copy of Clarification
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reasons = null,}) {
  return _then(_Clarification(
reasons: null == reasons ? _self._reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$AssistantResponse {

 String get requestId; String get intent; AssistantStatus get status; AssistantMessage get message; String? get transcript; Draft? get draft; Clarification? get clarification; Map<String, Object?>? get data; AudioPayload? get audio; String? get audioError; String? get receiptId;
/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AssistantResponseCopyWith<AssistantResponse> get copyWith => _$AssistantResponseCopyWithImpl<AssistantResponse>(this as AssistantResponse, _$identity);

  /// Serializes this AssistantResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AssistantResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AssistantResponse&&(identical(other.requestId, _this.requestId) || other.requestId == _this.requestId)&&(identical(other.intent, _this.intent) || other.intent == _this.intent)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.transcript, _this.transcript) || other.transcript == _this.transcript)&&(identical(other.draft, _this.draft) || other.draft == _this.draft)&&(identical(other.clarification, _this.clarification) || other.clarification == _this.clarification)&&const DeepCollectionEquality().equals(other.data, _this.data)&&(identical(other.audio, _this.audio) || other.audio == _this.audio)&&(identical(other.audioError, _this.audioError) || other.audioError == _this.audioError)&&(identical(other.receiptId, _this.receiptId) || other.receiptId == _this.receiptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AssistantResponse;
  return Object.hash(runtimeType,_this.requestId,_this.intent,_this.status,_this.message,_this.transcript,_this.draft,_this.clarification,const DeepCollectionEquality().hash(_this.data),_this.audio,_this.audioError,_this.receiptId);
}

@override
String toString() {
  final _this = this as AssistantResponse;
  return 'AssistantResponse(requestId: ${_this.requestId}, intent: ${_this.intent}, status: ${_this.status}, message: ${_this.message}, transcript: ${_this.transcript}, draft: ${_this.draft}, clarification: ${_this.clarification}, data: ${_this.data}, audio: ${_this.audio}, audioError: ${_this.audioError}, receiptId: ${_this.receiptId})';
}


}

/// @nodoc
abstract mixin class $AssistantResponseCopyWith<$Res>  {
  factory $AssistantResponseCopyWith(AssistantResponse value, $Res Function(AssistantResponse) _then) = _$AssistantResponseCopyWithImpl;
@useResult
$Res call({
 String requestId, String intent, AssistantStatus status, AssistantMessage message, String? transcript, Draft? draft, Clarification? clarification, Map<String, Object?>? data, AudioPayload? audio, String? audioError, String? receiptId
});


$AssistantMessageCopyWith<$Res> get message;$DraftCopyWith<$Res>? get draft;$ClarificationCopyWith<$Res>? get clarification;$AudioPayloadCopyWith<$Res>? get audio;

}
/// @nodoc
class _$AssistantResponseCopyWithImpl<$Res>
    implements $AssistantResponseCopyWith<$Res> {
  _$AssistantResponseCopyWithImpl(this._self, this._then);

  final AssistantResponse _self;
  final $Res Function(AssistantResponse) _then;

/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? requestId = null,Object? intent = null,Object? status = null,Object? message = null,Object? transcript = freezed,Object? draft = freezed,Object? clarification = freezed,Object? data = freezed,Object? audio = freezed,Object? audioError = freezed,Object? receiptId = freezed,}) {
  return _then(AssistantResponse(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,intent: null == intent ? _self.intent : intent // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AssistantStatus,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as AssistantMessage,transcript: freezed == transcript ? _self.transcript : transcript // ignore: cast_nullable_to_non_nullable
as String?,draft: freezed == draft ? _self.draft : draft // ignore: cast_nullable_to_non_nullable
as Draft?,clarification: freezed == clarification ? _self.clarification : clarification // ignore: cast_nullable_to_non_nullable
as Clarification?,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,audio: freezed == audio ? _self.audio : audio // ignore: cast_nullable_to_non_nullable
as AudioPayload?,audioError: freezed == audioError ? _self.audioError : audioError // ignore: cast_nullable_to_non_nullable
as String?,receiptId: freezed == receiptId ? _self.receiptId : receiptId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AssistantMessageCopyWith<$Res> get message {
  
  return $AssistantMessageCopyWith<$Res>(_self.message, (value) {
    return _then(_self.copyWith(message: value));
  });
}/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DraftCopyWith<$Res>? get draft {
    if (_self.draft == null) {
    return null;
  }

  return $DraftCopyWith<$Res>(_self.draft!, (value) {
    return _then(_self.copyWith(draft: value));
  });
}/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClarificationCopyWith<$Res>? get clarification {
    if (_self.clarification == null) {
    return null;
  }

  return $ClarificationCopyWith<$Res>(_self.clarification!, (value) {
    return _then(_self.copyWith(clarification: value));
  });
}/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AudioPayloadCopyWith<$Res>? get audio {
    if (_self.audio == null) {
    return null;
  }

  return $AudioPayloadCopyWith<$Res>(_self.audio!, (value) {
    return _then(_self.copyWith(audio: value));
  });
}
}


/// Adds pattern-matching-related methods to [AssistantResponse].
extension AssistantResponsePatterns on AssistantResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AssistantResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AssistantResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AssistantResponse value)  $default,){
final _that = this;
switch (_that) {
case _AssistantResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AssistantResponse value)?  $default,){
final _that = this;
switch (_that) {
case _AssistantResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String requestId,  String intent,  AssistantStatus status,  AssistantMessage message,  String? transcript,  Draft? draft,  Clarification? clarification,  Map<String, Object?>? data,  AudioPayload? audio,  String? audioError,  String? receiptId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AssistantResponse() when $default != null:
return $default(_that.requestId,_that.intent,_that.status,_that.message,_that.transcript,_that.draft,_that.clarification,_that.data,_that.audio,_that.audioError,_that.receiptId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String requestId,  String intent,  AssistantStatus status,  AssistantMessage message,  String? transcript,  Draft? draft,  Clarification? clarification,  Map<String, Object?>? data,  AudioPayload? audio,  String? audioError,  String? receiptId)  $default,) {final _that = this;
switch (_that) {
case _AssistantResponse():
return $default(_that.requestId,_that.intent,_that.status,_that.message,_that.transcript,_that.draft,_that.clarification,_that.data,_that.audio,_that.audioError,_that.receiptId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String requestId,  String intent,  AssistantStatus status,  AssistantMessage message,  String? transcript,  Draft? draft,  Clarification? clarification,  Map<String, Object?>? data,  AudioPayload? audio,  String? audioError,  String? receiptId)?  $default,) {final _that = this;
switch (_that) {
case _AssistantResponse() when $default != null:
return $default(_that.requestId,_that.intent,_that.status,_that.message,_that.transcript,_that.draft,_that.clarification,_that.data,_that.audio,_that.audioError,_that.receiptId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AssistantResponse implements AssistantResponse {
  const _AssistantResponse({required this.requestId, required this.intent, required this.status, required this.message, this.transcript, this.draft, this.clarification,  Map<String, Object?>? data, this.audio, this.audioError, this.receiptId}): _data = data;
  factory _AssistantResponse.fromJson(Map<String, dynamic> json) => _$AssistantResponseFromJson(json);

@override final  String requestId;
@override final  String intent;
@override final  AssistantStatus status;
@override final  AssistantMessage message;
@override final  String? transcript;
@override final  Draft? draft;
@override final  Clarification? clarification;
 final  Map<String, Object?>? _data;
@override Map<String, Object?>? get data {
  final value = _data;
  if (value == null) return null;
  if (_data is EqualUnmodifiableMapView) return _data;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

@override final  AudioPayload? audio;
@override final  String? audioError;
@override final  String? receiptId;

/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AssistantResponseCopyWith<_AssistantResponse> get copyWith => __$AssistantResponseCopyWithImpl<_AssistantResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AssistantResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AssistantResponse&&(identical(other.requestId, requestId) || other.requestId == requestId)&&(identical(other.intent, intent) || other.intent == intent)&&(identical(other.status, status) || other.status == status)&&(identical(other.message, message) || other.message == message)&&(identical(other.transcript, transcript) || other.transcript == transcript)&&(identical(other.draft, draft) || other.draft == draft)&&(identical(other.clarification, clarification) || other.clarification == clarification)&&const DeepCollectionEquality().equals(other.data, _data)&&(identical(other.audio, audio) || other.audio == audio)&&(identical(other.audioError, audioError) || other.audioError == audioError)&&(identical(other.receiptId, receiptId) || other.receiptId == receiptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,requestId,intent,status,message,transcript,draft,clarification,const DeepCollectionEquality().hash(_data),audio,audioError,receiptId);
}

@override
String toString() {
    return 'AssistantResponse(requestId: $requestId, intent: $intent, status: $status, message: $message, transcript: $transcript, draft: $draft, clarification: $clarification, data: $data, audio: $audio, audioError: $audioError, receiptId: $receiptId)';
}


}

/// @nodoc
abstract mixin class _$AssistantResponseCopyWith<$Res> implements $AssistantResponseCopyWith<$Res> {
  factory _$AssistantResponseCopyWith(_AssistantResponse value, $Res Function(_AssistantResponse) _then) = __$AssistantResponseCopyWithImpl;
@override @useResult
$Res call({
 String requestId, String intent, AssistantStatus status, AssistantMessage message, String? transcript, Draft? draft, Clarification? clarification, Map<String, Object?>? data, AudioPayload? audio, String? audioError, String? receiptId
});


@override $AssistantMessageCopyWith<$Res> get message;@override $DraftCopyWith<$Res>? get draft;@override $ClarificationCopyWith<$Res>? get clarification;@override $AudioPayloadCopyWith<$Res>? get audio;

}
/// @nodoc
class __$AssistantResponseCopyWithImpl<$Res>
    implements _$AssistantResponseCopyWith<$Res> {
  __$AssistantResponseCopyWithImpl(this._self, this._then);

  final _AssistantResponse _self;
  final $Res Function(_AssistantResponse) _then;

/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? requestId = null,Object? intent = null,Object? status = null,Object? message = null,Object? transcript = freezed,Object? draft = freezed,Object? clarification = freezed,Object? data = freezed,Object? audio = freezed,Object? audioError = freezed,Object? receiptId = freezed,}) {
  return _then(_AssistantResponse(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,intent: null == intent ? _self.intent : intent // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AssistantStatus,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as AssistantMessage,transcript: freezed == transcript ? _self.transcript : transcript // ignore: cast_nullable_to_non_nullable
as String?,draft: freezed == draft ? _self.draft : draft // ignore: cast_nullable_to_non_nullable
as Draft?,clarification: freezed == clarification ? _self.clarification : clarification // ignore: cast_nullable_to_non_nullable
as Clarification?,data: freezed == data ? _self._data : data // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,audio: freezed == audio ? _self.audio : audio // ignore: cast_nullable_to_non_nullable
as AudioPayload?,audioError: freezed == audioError ? _self.audioError : audioError // ignore: cast_nullable_to_non_nullable
as String?,receiptId: freezed == receiptId ? _self.receiptId : receiptId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AssistantMessageCopyWith<$Res> get message {
  
  return $AssistantMessageCopyWith<$Res>(_self.message, (value) {
    return _then(_self.copyWith(message: value));
  });
}/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DraftCopyWith<$Res>? get draft {
    if (_self.draft == null) {
    return null;
  }

  return $DraftCopyWith<$Res>(_self.draft!, (value) {
    return _then(_self.copyWith(draft: value));
  });
}/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClarificationCopyWith<$Res>? get clarification {
    if (_self.clarification == null) {
    return null;
  }

  return $ClarificationCopyWith<$Res>(_self.clarification!, (value) {
    return _then(_self.copyWith(clarification: value));
  });
}/// Create a copy of AssistantResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AudioPayloadCopyWith<$Res>? get audio {
    if (_self.audio == null) {
    return null;
  }

  return $AudioPayloadCopyWith<$Res>(_self.audio!, (value) {
    return _then(_self.copyWith(audio: value));
  });
}
}


/// @nodoc
mixin _$ConfirmResult {

 String get draftId; bool get replayed; List<String> get transactionIds; AssistantMessage get message; AudioPayload? get audio; String? get audioError;
/// Create a copy of ConfirmResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConfirmResultCopyWith<ConfirmResult> get copyWith => _$ConfirmResultCopyWithImpl<ConfirmResult>(this as ConfirmResult, _$identity);

  /// Serializes this ConfirmResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ConfirmResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConfirmResult&&(identical(other.draftId, _this.draftId) || other.draftId == _this.draftId)&&(identical(other.replayed, _this.replayed) || other.replayed == _this.replayed)&&const DeepCollectionEquality().equals(other.transactionIds, _this.transactionIds)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.audio, _this.audio) || other.audio == _this.audio)&&(identical(other.audioError, _this.audioError) || other.audioError == _this.audioError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ConfirmResult;
  return Object.hash(runtimeType,_this.draftId,_this.replayed,const DeepCollectionEquality().hash(_this.transactionIds),_this.message,_this.audio,_this.audioError);
}

@override
String toString() {
  final _this = this as ConfirmResult;
  return 'ConfirmResult(draftId: ${_this.draftId}, replayed: ${_this.replayed}, transactionIds: ${_this.transactionIds}, message: ${_this.message}, audio: ${_this.audio}, audioError: ${_this.audioError})';
}


}

/// @nodoc
abstract mixin class $ConfirmResultCopyWith<$Res>  {
  factory $ConfirmResultCopyWith(ConfirmResult value, $Res Function(ConfirmResult) _then) = _$ConfirmResultCopyWithImpl;
@useResult
$Res call({
 String draftId, bool replayed, List<String> transactionIds, AssistantMessage message, AudioPayload? audio, String? audioError
});


$AssistantMessageCopyWith<$Res> get message;$AudioPayloadCopyWith<$Res>? get audio;

}
/// @nodoc
class _$ConfirmResultCopyWithImpl<$Res>
    implements $ConfirmResultCopyWith<$Res> {
  _$ConfirmResultCopyWithImpl(this._self, this._then);

  final ConfirmResult _self;
  final $Res Function(ConfirmResult) _then;

/// Create a copy of ConfirmResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? draftId = null,Object? replayed = null,Object? transactionIds = null,Object? message = null,Object? audio = freezed,Object? audioError = freezed,}) {
  return _then(ConfirmResult(
draftId: null == draftId ? _self.draftId : draftId // ignore: cast_nullable_to_non_nullable
as String,replayed: null == replayed ? _self.replayed : replayed // ignore: cast_nullable_to_non_nullable
as bool,transactionIds: null == transactionIds ? _self.transactionIds : transactionIds // ignore: cast_nullable_to_non_nullable
as List<String>,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as AssistantMessage,audio: freezed == audio ? _self.audio : audio // ignore: cast_nullable_to_non_nullable
as AudioPayload?,audioError: freezed == audioError ? _self.audioError : audioError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of ConfirmResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AssistantMessageCopyWith<$Res> get message {
  
  return $AssistantMessageCopyWith<$Res>(_self.message, (value) {
    return _then(_self.copyWith(message: value));
  });
}/// Create a copy of ConfirmResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AudioPayloadCopyWith<$Res>? get audio {
    if (_self.audio == null) {
    return null;
  }

  return $AudioPayloadCopyWith<$Res>(_self.audio!, (value) {
    return _then(_self.copyWith(audio: value));
  });
}
}


/// Adds pattern-matching-related methods to [ConfirmResult].
extension ConfirmResultPatterns on ConfirmResult {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConfirmResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConfirmResult() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConfirmResult value)  $default,){
final _that = this;
switch (_that) {
case _ConfirmResult():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConfirmResult value)?  $default,){
final _that = this;
switch (_that) {
case _ConfirmResult() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String draftId,  bool replayed,  List<String> transactionIds,  AssistantMessage message,  AudioPayload? audio,  String? audioError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConfirmResult() when $default != null:
return $default(_that.draftId,_that.replayed,_that.transactionIds,_that.message,_that.audio,_that.audioError);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String draftId,  bool replayed,  List<String> transactionIds,  AssistantMessage message,  AudioPayload? audio,  String? audioError)  $default,) {final _that = this;
switch (_that) {
case _ConfirmResult():
return $default(_that.draftId,_that.replayed,_that.transactionIds,_that.message,_that.audio,_that.audioError);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String draftId,  bool replayed,  List<String> transactionIds,  AssistantMessage message,  AudioPayload? audio,  String? audioError)?  $default,) {final _that = this;
switch (_that) {
case _ConfirmResult() when $default != null:
return $default(_that.draftId,_that.replayed,_that.transactionIds,_that.message,_that.audio,_that.audioError);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ConfirmResult implements ConfirmResult {
  const _ConfirmResult({required this.draftId, required this.replayed, required  List<String> transactionIds, required this.message, this.audio, this.audioError}): _transactionIds = transactionIds;
  factory _ConfirmResult.fromJson(Map<String, dynamic> json) => _$ConfirmResultFromJson(json);

@override final  String draftId;
@override final  bool replayed;
 final  List<String> _transactionIds;
@override List<String> get transactionIds {
  if (_transactionIds is EqualUnmodifiableListView) return _transactionIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_transactionIds);
}

@override final  AssistantMessage message;
@override final  AudioPayload? audio;
@override final  String? audioError;

/// Create a copy of ConfirmResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConfirmResultCopyWith<_ConfirmResult> get copyWith => __$ConfirmResultCopyWithImpl<_ConfirmResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ConfirmResultToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConfirmResult&&(identical(other.draftId, draftId) || other.draftId == draftId)&&(identical(other.replayed, replayed) || other.replayed == replayed)&&const DeepCollectionEquality().equals(other.transactionIds, _transactionIds)&&(identical(other.message, message) || other.message == message)&&(identical(other.audio, audio) || other.audio == audio)&&(identical(other.audioError, audioError) || other.audioError == audioError));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,draftId,replayed,const DeepCollectionEquality().hash(_transactionIds),message,audio,audioError);
}

@override
String toString() {
    return 'ConfirmResult(draftId: $draftId, replayed: $replayed, transactionIds: $transactionIds, message: $message, audio: $audio, audioError: $audioError)';
}


}

/// @nodoc
abstract mixin class _$ConfirmResultCopyWith<$Res> implements $ConfirmResultCopyWith<$Res> {
  factory _$ConfirmResultCopyWith(_ConfirmResult value, $Res Function(_ConfirmResult) _then) = __$ConfirmResultCopyWithImpl;
@override @useResult
$Res call({
 String draftId, bool replayed, List<String> transactionIds, AssistantMessage message, AudioPayload? audio, String? audioError
});


@override $AssistantMessageCopyWith<$Res> get message;@override $AudioPayloadCopyWith<$Res>? get audio;

}
/// @nodoc
class __$ConfirmResultCopyWithImpl<$Res>
    implements _$ConfirmResultCopyWith<$Res> {
  __$ConfirmResultCopyWithImpl(this._self, this._then);

  final _ConfirmResult _self;
  final $Res Function(_ConfirmResult) _then;

/// Create a copy of ConfirmResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? draftId = null,Object? replayed = null,Object? transactionIds = null,Object? message = null,Object? audio = freezed,Object? audioError = freezed,}) {
  return _then(_ConfirmResult(
draftId: null == draftId ? _self.draftId : draftId // ignore: cast_nullable_to_non_nullable
as String,replayed: null == replayed ? _self.replayed : replayed // ignore: cast_nullable_to_non_nullable
as bool,transactionIds: null == transactionIds ? _self._transactionIds : transactionIds // ignore: cast_nullable_to_non_nullable
as List<String>,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as AssistantMessage,audio: freezed == audio ? _self.audio : audio // ignore: cast_nullable_to_non_nullable
as AudioPayload?,audioError: freezed == audioError ? _self.audioError : audioError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of ConfirmResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AssistantMessageCopyWith<$Res> get message {
  
  return $AssistantMessageCopyWith<$Res>(_self.message, (value) {
    return _then(_self.copyWith(message: value));
  });
}/// Create a copy of ConfirmResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AudioPayloadCopyWith<$Res>? get audio {
    if (_self.audio == null) {
    return null;
  }

  return $AudioPayloadCopyWith<$Res>(_self.audio!, (value) {
    return _then(_self.copyWith(audio: value));
  });
}
}

// dart format on
