// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'send_test_push_response202.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SendTestPushResponse202 {


/// Create a copy of SendTestPushResponse202
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SendTestPushResponse202CopyWith<SendTestPushResponse202> get copyWith => _$SendTestPushResponse202CopyWithImpl<SendTestPushResponse202>(this as SendTestPushResponse202, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SendTestPushResponse202;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SendTestPushResponse202&&(identical(other.msgId, _this.msgId) || other.msgId == _this.msgId));
}


@override
int get hashCode {
  final _this = this as SendTestPushResponse202;
  return Object.hash(runtimeType,_this.msgId);
}

@override
String toString() {
  final _this = this as SendTestPushResponse202;
  return 'SendTestPushResponse202(msgId: ${_this.msgId})';
}


}

/// @nodoc
abstract mixin class $SendTestPushResponse202CopyWith<$Res>  {
  factory $SendTestPushResponse202CopyWith(SendTestPushResponse202 value, $Res Function(SendTestPushResponse202) _then) = _$SendTestPushResponse202CopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String msgId
});




}
/// @nodoc
class _$SendTestPushResponse202CopyWithImpl<$Res>
    implements $SendTestPushResponse202CopyWith<$Res> {
  _$SendTestPushResponse202CopyWithImpl(this._self, this._then);

  final SendTestPushResponse202 _self;
  final $Res Function(SendTestPushResponse202) _then;

/// Create a copy of SendTestPushResponse202
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? msgId = null,}) {
  return _then(SendTestPushResponse202(
msgId: null == msgId ? _self.msgId : msgId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SendTestPushResponse202].
extension SendTestPushResponse202Patterns on SendTestPushResponse202 {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({required TResult orElse(),}){
final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({required TResult orElse(),}) {final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
  return null;

}
}

}

// dart format on
