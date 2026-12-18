// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SessionUpdate {


/// Create a copy of SessionUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionUpdateCopyWith<SessionUpdate> get copyWith => _$SessionUpdateCopyWithImpl<SessionUpdate>(this as SessionUpdate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SessionUpdate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionUpdate&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.pinned, _this.pinned) || other.pinned == _this.pinned)&&(identical(other.archived, _this.archived) || other.archived == _this.archived)&&(identical(other.hidden, _this.hidden) || other.hidden == _this.hidden)&&(identical(other.unread, _this.unread) || other.unread == _this.unread));
}


@override
int get hashCode {
  final _this = this as SessionUpdate;
  return Object.hash(runtimeType,_this.title,_this.pinned,_this.archived,_this.hidden,_this.unread);
}

@override
String toString() {
  final _this = this as SessionUpdate;
  return 'SessionUpdate(title: ${_this.title}, pinned: ${_this.pinned}, archived: ${_this.archived}, hidden: ${_this.hidden}, unread: ${_this.unread})';
}


}

/// @nodoc
abstract mixin class $SessionUpdateCopyWith<$Res>  {
  factory $SessionUpdateCopyWith(SessionUpdate value, $Res Function(SessionUpdate) _then) = _$SessionUpdateCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? title,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? pinned,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? archived,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? hidden,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? unread
});




}
/// @nodoc
class _$SessionUpdateCopyWithImpl<$Res>
    implements $SessionUpdateCopyWith<$Res> {
  _$SessionUpdateCopyWithImpl(this._self, this._then);

  final SessionUpdate _self;
  final $Res Function(SessionUpdate) _then;

/// Create a copy of SessionUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = freezed,Object? pinned = freezed,Object? archived = freezed,Object? hidden = freezed,Object? unread = freezed,}) {
  return _then(SessionUpdate(
title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,pinned: freezed == pinned ? _self.pinned : pinned // ignore: cast_nullable_to_non_nullable
as bool?,archived: freezed == archived ? _self.archived : archived // ignore: cast_nullable_to_non_nullable
as bool?,hidden: freezed == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool?,unread: freezed == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [SessionUpdate].
extension SessionUpdatePatterns on SessionUpdate {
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
