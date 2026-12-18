// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'capabilities_features.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CapabilitiesFeatures {


/// Create a copy of CapabilitiesFeatures
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CapabilitiesFeaturesCopyWith<CapabilitiesFeatures> get copyWith => _$CapabilitiesFeaturesCopyWithImpl<CapabilitiesFeatures>(this as CapabilitiesFeatures, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CapabilitiesFeatures;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CapabilitiesFeatures&&(identical(other.runs, _this.runs) || other.runs == _this.runs)&&(identical(other.approvals, _this.approvals) || other.approvals == _this.approvals)&&(identical(other.clarify, _this.clarify) || other.clarify == _this.clarify)&&(identical(other.chatTransport, _this.chatTransport) || other.chatTransport == _this.chatTransport)&&const DeepCollectionEquality().equals(other.push, _this.push)&&(identical(other.ntfyUrl, _this.ntfyUrl) || other.ntfyUrl == _this.ntfyUrl)&&const DeepCollectionEquality().equals(other.hermes, _this.hermes)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CapabilitiesFeatures;
  return Object.hash(runtimeType,_this.runs,_this.approvals,_this.clarify,_this.chatTransport,const DeepCollectionEquality().hash(_this.push),_this.ntfyUrl,const DeepCollectionEquality().hash(_this.hermes),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CapabilitiesFeatures;
  return 'CapabilitiesFeatures(runs: ${_this.runs}, approvals: ${_this.approvals}, clarify: ${_this.clarify}, chatTransport: ${_this.chatTransport}, push: ${_this.push}, ntfyUrl: ${_this.ntfyUrl}, hermes: ${_this.hermes}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CapabilitiesFeaturesCopyWith<$Res>  {
  factory $CapabilitiesFeaturesCopyWith(CapabilitiesFeatures value, $Res Function(CapabilitiesFeatures) _then) = _$CapabilitiesFeaturesCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool runs,@JsonKey(required: true, disallowNullValue: true) bool approvals,@JsonKey(required: true, disallowNullValue: true) bool clarify,@JsonKey(required: true, disallowNullValue: true, fromJson: CapabilitiesFeatures._read_chatTransport, toJson: CapabilitiesFeatures._write_chatTransport) CapabilitiesFeaturesChatTransport chatTransport,@JsonKey(required: true, disallowNullValue: true, fromJson: CapabilitiesFeatures._read_push, toJson: CapabilitiesFeatures._write_push) List<CapabilitiesFeaturesPushItem> push,@JsonKey(required: true) String? ntfyUrl,@JsonKey(disallowNullValue: true, includeIfNull: false) List<HermesFeature>? hermes,@JsonKey(readValue: CapabilitiesFeatures._extras, fromJson: CapabilitiesFeatures._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CapabilitiesFeaturesCopyWithImpl<$Res>
    implements $CapabilitiesFeaturesCopyWith<$Res> {
  _$CapabilitiesFeaturesCopyWithImpl(this._self, this._then);

  final CapabilitiesFeatures _self;
  final $Res Function(CapabilitiesFeatures) _then;

/// Create a copy of CapabilitiesFeatures
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? runs = null,Object? approvals = null,Object? clarify = null,Object? chatTransport = null,Object? push = null,Object? ntfyUrl = freezed,Object? hermes = freezed,Object? additionalProperties = null,}) {
  return _then(CapabilitiesFeatures(
runs: null == runs ? _self.runs : runs // ignore: cast_nullable_to_non_nullable
as bool,approvals: null == approvals ? _self.approvals : approvals // ignore: cast_nullable_to_non_nullable
as bool,clarify: null == clarify ? _self.clarify : clarify // ignore: cast_nullable_to_non_nullable
as bool,chatTransport: null == chatTransport ? _self.chatTransport : chatTransport // ignore: cast_nullable_to_non_nullable
as CapabilitiesFeaturesChatTransport,push: null == push ? _self.push : push // ignore: cast_nullable_to_non_nullable
as List<CapabilitiesFeaturesPushItem>,ntfyUrl: freezed == ntfyUrl ? _self.ntfyUrl : ntfyUrl // ignore: cast_nullable_to_non_nullable
as String?,hermes: freezed == hermes ? _self.hermes : hermes // ignore: cast_nullable_to_non_nullable
as List<HermesFeature>?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CapabilitiesFeatures].
extension CapabilitiesFeaturesPatterns on CapabilitiesFeatures {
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
