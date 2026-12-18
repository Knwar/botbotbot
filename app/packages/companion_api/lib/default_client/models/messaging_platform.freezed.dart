// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'messaging_platform.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MessagingPlatform {


/// Create a copy of MessagingPlatform
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MessagingPlatformCopyWith<MessagingPlatform> get copyWith => _$MessagingPlatformCopyWithImpl<MessagingPlatform>(this as MessagingPlatform, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MessagingPlatform;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MessagingPlatform&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.docsUrl, _this.docsUrl) || other.docsUrl == _this.docsUrl)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.configured, _this.configured) || other.configured == _this.configured)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.errorMessage, _this.errorMessage) || other.errorMessage == _this.errorMessage)&&(identical(other.gatewayRunning, _this.gatewayRunning) || other.gatewayRunning == _this.gatewayRunning)&&const DeepCollectionEquality().equals(other.fields, _this.fields)&&(identical(other.whatsappMode, _this.whatsappMode) || other.whatsappMode == _this.whatsappMode)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MessagingPlatform;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.docsUrl,_this.enabled,_this.configured,_this.state,_this.errorMessage,_this.gatewayRunning,const DeepCollectionEquality().hash(_this.fields),_this.whatsappMode,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MessagingPlatform;
  return 'MessagingPlatform(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, docsUrl: ${_this.docsUrl}, enabled: ${_this.enabled}, configured: ${_this.configured}, state: ${_this.state}, errorMessage: ${_this.errorMessage}, gatewayRunning: ${_this.gatewayRunning}, fields: ${_this.fields}, whatsappMode: ${_this.whatsappMode}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MessagingPlatformCopyWith<$Res>  {
  factory $MessagingPlatformCopyWith(MessagingPlatform value, $Res Function(MessagingPlatform) _then) = _$MessagingPlatformCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true) String? docsUrl,@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(required: true, disallowNullValue: true) bool configured,@JsonKey(required: true, disallowNullValue: true) String state,@JsonKey(required: true) String? errorMessage,@JsonKey(required: true, disallowNullValue: true) bool gatewayRunning,@JsonKey(required: true, disallowNullValue: true) List<MessagingField> fields,@JsonKey(required: true) String? whatsappMode,@JsonKey(readValue: MessagingPlatform._extras, fromJson: MessagingPlatform._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MessagingPlatformCopyWithImpl<$Res>
    implements $MessagingPlatformCopyWith<$Res> {
  _$MessagingPlatformCopyWithImpl(this._self, this._then);

  final MessagingPlatform _self;
  final $Res Function(MessagingPlatform) _then;

/// Create a copy of MessagingPlatform
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = null,Object? docsUrl = freezed,Object? enabled = null,Object? configured = null,Object? state = null,Object? errorMessage = freezed,Object? gatewayRunning = null,Object? fields = null,Object? whatsappMode = freezed,Object? additionalProperties = null,}) {
  return _then(MessagingPlatform(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,docsUrl: freezed == docsUrl ? _self.docsUrl : docsUrl // ignore: cast_nullable_to_non_nullable
as String?,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,configured: null == configured ? _self.configured : configured // ignore: cast_nullable_to_non_nullable
as bool,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,gatewayRunning: null == gatewayRunning ? _self.gatewayRunning : gatewayRunning // ignore: cast_nullable_to_non_nullable
as bool,fields: null == fields ? _self.fields : fields // ignore: cast_nullable_to_non_nullable
as List<MessagingField>,whatsappMode: freezed == whatsappMode ? _self.whatsappMode : whatsappMode // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MessagingPlatform].
extension MessagingPlatformPatterns on MessagingPlatform {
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
