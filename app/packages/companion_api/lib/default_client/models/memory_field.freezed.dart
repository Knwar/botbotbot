// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'memory_field.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemoryField {


/// Create a copy of MemoryField
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemoryFieldCopyWith<MemoryField> get copyWith => _$MemoryFieldCopyWithImpl<MemoryField>(this as MemoryField, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemoryField;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemoryField&&(identical(other.key, _this.key) || other.key == _this.key)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.placeholder, _this.placeholder) || other.placeholder == _this.placeholder)&&(identical(other.required2, _this.required2) || other.required2 == _this.required2)&&(identical(other.set2, _this.set2) || other.set2 == _this.set2)&&(identical(other.value, _this.value) || other.value == _this.value)&&(identical(other.url, _this.url) || other.url == _this.url)&&const DeepCollectionEquality().equals(other.options, _this.options)&&const DeepCollectionEquality().equals(other.showWhen, _this.showWhen)&&(identical(other.minimum, _this.minimum) || other.minimum == _this.minimum)&&(identical(other.maximum, _this.maximum) || other.maximum == _this.maximum)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemoryField;
  return Object.hash(runtimeType,_this.key,_this.label,_this.kind,_this.description,_this.placeholder,_this.required2,_this.set2,_this.value,_this.url,const DeepCollectionEquality().hash(_this.options),const DeepCollectionEquality().hash(_this.showWhen),_this.minimum,_this.maximum,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MemoryField;
  return 'MemoryField(key: ${_this.key}, label: ${_this.label}, kind: ${_this.kind}, description: ${_this.description}, placeholder: ${_this.placeholder}, required2: ${_this.required2}, set2: ${_this.set2}, value: ${_this.value}, url: ${_this.url}, options: ${_this.options}, showWhen: ${_this.showWhen}, minimum: ${_this.minimum}, maximum: ${_this.maximum}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemoryFieldCopyWith<$Res>  {
  factory $MemoryFieldCopyWith(MemoryField value, $Res Function(MemoryField) _then) = _$MemoryFieldCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String key,@JsonKey(required: true, disallowNullValue: true) String label,@JsonKey(required: true, disallowNullValue: true, fromJson: MemoryField._read_kind, toJson: MemoryField._write_kind) MemoryFieldKind kind,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true, disallowNullValue: true) String placeholder,@JsonKey(name: "required", required: true, disallowNullValue: true) bool required2,@JsonKey(name: "set", required: true, disallowNullValue: true) bool set2,@JsonKey(required: true) String? value,@JsonKey(required: true) String? url,@JsonKey(required: true, disallowNullValue: true) List<MemoryFieldOption> options,@JsonKey(required: true, disallowNullValue: true) List<MemoryFieldCondition> showWhen,@JsonKey(required: true) num? minimum,@JsonKey(required: true) num? maximum,@JsonKey(readValue: MemoryField._extras, fromJson: MemoryField._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MemoryFieldCopyWithImpl<$Res>
    implements $MemoryFieldCopyWith<$Res> {
  _$MemoryFieldCopyWithImpl(this._self, this._then);

  final MemoryField _self;
  final $Res Function(MemoryField) _then;

/// Create a copy of MemoryField
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? key = null,Object? label = null,Object? kind = null,Object? description = null,Object? placeholder = null,Object? required2 = null,Object? set2 = null,Object? value = freezed,Object? url = freezed,Object? options = null,Object? showWhen = null,Object? minimum = freezed,Object? maximum = freezed,Object? additionalProperties = null,}) {
  return _then(MemoryField(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as MemoryFieldKind,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,placeholder: null == placeholder ? _self.placeholder : placeholder // ignore: cast_nullable_to_non_nullable
as String,required2: null == required2 ? _self.required2 : required2 // ignore: cast_nullable_to_non_nullable
as bool,set2: null == set2 ? _self.set2 : set2 // ignore: cast_nullable_to_non_nullable
as bool,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,options: null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as List<MemoryFieldOption>,showWhen: null == showWhen ? _self.showWhen : showWhen // ignore: cast_nullable_to_non_nullable
as List<MemoryFieldCondition>,minimum: freezed == minimum ? _self.minimum : minimum // ignore: cast_nullable_to_non_nullable
as num?,maximum: freezed == maximum ? _self.maximum : maximum // ignore: cast_nullable_to_non_nullable
as num?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemoryField].
extension MemoryFieldPatterns on MemoryField {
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
