// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'memory_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemoryProvider {


/// Create a copy of MemoryProvider
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemoryProviderCopyWith<MemoryProvider> get copyWith => _$MemoryProviderCopyWithImpl<MemoryProvider>(this as MemoryProvider, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemoryProvider;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemoryProvider&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.configured, _this.configured) || other.configured == _this.configured)&&(identical(other.dependenciesInstalled, _this.dependenciesInstalled) || other.dependenciesInstalled == _this.dependenciesInstalled)&&(identical(other.hasSetupSteps, _this.hasSetupSteps) || other.hasSetupSteps == _this.hasSetupSteps)&&const DeepCollectionEquality().equals(other.requiredEnv, _this.requiredEnv)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemoryProvider;
  return Object.hash(runtimeType,_this.name,_this.description,_this.status,_this.configured,_this.dependenciesInstalled,_this.hasSetupSteps,const DeepCollectionEquality().hash(_this.requiredEnv),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MemoryProvider;
  return 'MemoryProvider(name: ${_this.name}, description: ${_this.description}, status: ${_this.status}, configured: ${_this.configured}, dependenciesInstalled: ${_this.dependenciesInstalled}, hasSetupSteps: ${_this.hasSetupSteps}, requiredEnv: ${_this.requiredEnv}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemoryProviderCopyWith<$Res>  {
  factory $MemoryProviderCopyWith(MemoryProvider value, $Res Function(MemoryProvider) _then) = _$MemoryProviderCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true, disallowNullValue: true, fromJson: MemoryProvider._read_status, toJson: MemoryProvider._write_status) MemoryProviderStatus status,@JsonKey(required: true, disallowNullValue: true) bool configured,@JsonKey(required: true, disallowNullValue: true) bool dependenciesInstalled,@JsonKey(required: true, disallowNullValue: true) bool hasSetupSteps,@JsonKey(required: true, disallowNullValue: true) List<String> requiredEnv,@JsonKey(readValue: MemoryProvider._extras, fromJson: MemoryProvider._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MemoryProviderCopyWithImpl<$Res>
    implements $MemoryProviderCopyWith<$Res> {
  _$MemoryProviderCopyWithImpl(this._self, this._then);

  final MemoryProvider _self;
  final $Res Function(MemoryProvider) _then;

/// Create a copy of MemoryProvider
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? description = null,Object? status = null,Object? configured = null,Object? dependenciesInstalled = null,Object? hasSetupSteps = null,Object? requiredEnv = null,Object? additionalProperties = null,}) {
  return _then(MemoryProvider(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MemoryProviderStatus,configured: null == configured ? _self.configured : configured // ignore: cast_nullable_to_non_nullable
as bool,dependenciesInstalled: null == dependenciesInstalled ? _self.dependenciesInstalled : dependenciesInstalled // ignore: cast_nullable_to_non_nullable
as bool,hasSetupSteps: null == hasSetupSteps ? _self.hasSetupSteps : hasSetupSteps // ignore: cast_nullable_to_non_nullable
as bool,requiredEnv: null == requiredEnv ? _self.requiredEnv : requiredEnv // ignore: cast_nullable_to_non_nullable
as List<String>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemoryProvider].
extension MemoryProviderPatterns on MemoryProvider {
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
