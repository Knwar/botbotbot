// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plugin_catalog_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PluginCatalogEntry {


/// Create a copy of PluginCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginCatalogEntryCopyWith<PluginCatalogEntry> get copyWith => _$PluginCatalogEntryCopyWithImpl<PluginCatalogEntry>(this as PluginCatalogEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PluginCatalogEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginCatalogEntry&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.tier, _this.tier) || other.tier == _this.tier)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.docsUrl, _this.docsUrl) || other.docsUrl == _this.docsUrl)&&const DeepCollectionEquality().equals(other.requiresEnv, _this.requiresEnv)&&(identical(other.installed, _this.installed) || other.installed == _this.installed)&&(identical(other.updateAvailable, _this.updateAvailable) || other.updateAvailable == _this.updateAvailable)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as PluginCatalogEntry;
  return Object.hash(runtimeType,_this.name,_this.title,_this.description,_this.tier,_this.category,_this.version,_this.docsUrl,const DeepCollectionEquality().hash(_this.requiresEnv),_this.installed,_this.updateAvailable,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as PluginCatalogEntry;
  return 'PluginCatalogEntry(name: ${_this.name}, title: ${_this.title}, description: ${_this.description}, tier: ${_this.tier}, category: ${_this.category}, version: ${_this.version}, docsUrl: ${_this.docsUrl}, requiresEnv: ${_this.requiresEnv}, installed: ${_this.installed}, updateAvailable: ${_this.updateAvailable}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $PluginCatalogEntryCopyWith<$Res>  {
  factory $PluginCatalogEntryCopyWith(PluginCatalogEntry value, $Res Function(PluginCatalogEntry) _then) = _$PluginCatalogEntryCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String title,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true, disallowNullValue: true) String tier,@JsonKey(required: true, disallowNullValue: true) String category,@JsonKey(required: true) String? version,@JsonKey(required: true) String? docsUrl,@JsonKey(required: true, disallowNullValue: true) List<String> requiresEnv,@JsonKey(required: true, disallowNullValue: true) bool installed,@JsonKey(required: true, disallowNullValue: true) bool updateAvailable,@JsonKey(readValue: PluginCatalogEntry._extras, fromJson: PluginCatalogEntry._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$PluginCatalogEntryCopyWithImpl<$Res>
    implements $PluginCatalogEntryCopyWith<$Res> {
  _$PluginCatalogEntryCopyWithImpl(this._self, this._then);

  final PluginCatalogEntry _self;
  final $Res Function(PluginCatalogEntry) _then;

/// Create a copy of PluginCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? title = null,Object? description = null,Object? tier = null,Object? category = null,Object? version = freezed,Object? docsUrl = freezed,Object? requiresEnv = null,Object? installed = null,Object? updateAvailable = null,Object? additionalProperties = null,}) {
  return _then(PluginCatalogEntry(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,version: freezed == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String?,docsUrl: freezed == docsUrl ? _self.docsUrl : docsUrl // ignore: cast_nullable_to_non_nullable
as String?,requiresEnv: null == requiresEnv ? _self.requiresEnv : requiresEnv // ignore: cast_nullable_to_non_nullable
as List<String>,installed: null == installed ? _self.installed : installed // ignore: cast_nullable_to_non_nullable
as bool,updateAvailable: null == updateAvailable ? _self.updateAvailable : updateAvailable // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [PluginCatalogEntry].
extension PluginCatalogEntryPatterns on PluginCatalogEntry {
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
