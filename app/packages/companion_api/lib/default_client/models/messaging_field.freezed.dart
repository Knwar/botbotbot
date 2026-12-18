// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'messaging_field.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MessagingField {


/// Create a copy of MessagingField
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MessagingFieldCopyWith<MessagingField> get copyWith => _$MessagingFieldCopyWithImpl<MessagingField>(this as MessagingField, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MessagingField;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MessagingField&&(identical(other.key, _this.key) || other.key == _this.key)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.help, _this.help) || other.help == _this.help)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.required2, _this.required2) || other.required2 == _this.required2)&&(identical(other.secret, _this.secret) || other.secret == _this.secret)&&(identical(other.list, _this.list) || other.list == _this.list)&&(identical(other.advanced, _this.advanced) || other.advanced == _this.advanced)&&(identical(other.set2, _this.set2) || other.set2 == _this.set2)&&(identical(other.value, _this.value) || other.value == _this.value)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MessagingField;
  return Object.hash(runtimeType,_this.key,_this.label,_this.description,_this.help,_this.url,_this.required2,_this.secret,_this.list,_this.advanced,_this.set2,_this.value,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MessagingField;
  return 'MessagingField(key: ${_this.key}, label: ${_this.label}, description: ${_this.description}, help: ${_this.help}, url: ${_this.url}, required2: ${_this.required2}, secret: ${_this.secret}, list: ${_this.list}, advanced: ${_this.advanced}, set2: ${_this.set2}, value: ${_this.value}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MessagingFieldCopyWith<$Res>  {
  factory $MessagingFieldCopyWith(MessagingField value, $Res Function(MessagingField) _then) = _$MessagingFieldCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String key,@JsonKey(required: true, disallowNullValue: true) String label,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true, disallowNullValue: true) String help,@JsonKey(required: true) String? url,@JsonKey(name: "required", required: true, disallowNullValue: true) bool required2,@JsonKey(required: true, disallowNullValue: true) bool secret,@JsonKey(required: true, disallowNullValue: true) bool list,@JsonKey(required: true, disallowNullValue: true) bool advanced,@JsonKey(name: "set", required: true, disallowNullValue: true) bool set2,@JsonKey(required: true) String? value,@JsonKey(readValue: MessagingField._extras, fromJson: MessagingField._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MessagingFieldCopyWithImpl<$Res>
    implements $MessagingFieldCopyWith<$Res> {
  _$MessagingFieldCopyWithImpl(this._self, this._then);

  final MessagingField _self;
  final $Res Function(MessagingField) _then;

/// Create a copy of MessagingField
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? key = null,Object? label = null,Object? description = null,Object? help = null,Object? url = freezed,Object? required2 = null,Object? secret = null,Object? list = null,Object? advanced = null,Object? set2 = null,Object? value = freezed,Object? additionalProperties = null,}) {
  return _then(MessagingField(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,help: null == help ? _self.help : help // ignore: cast_nullable_to_non_nullable
as String,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,required2: null == required2 ? _self.required2 : required2 // ignore: cast_nullable_to_non_nullable
as bool,secret: null == secret ? _self.secret : secret // ignore: cast_nullable_to_non_nullable
as bool,list: null == list ? _self.list : list // ignore: cast_nullable_to_non_nullable
as bool,advanced: null == advanced ? _self.advanced : advanced // ignore: cast_nullable_to_non_nullable
as bool,set2: null == set2 ? _self.set2 : set2 // ignore: cast_nullable_to_non_nullable
as bool,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MessagingField].
extension MessagingFieldPatterns on MessagingField {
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
