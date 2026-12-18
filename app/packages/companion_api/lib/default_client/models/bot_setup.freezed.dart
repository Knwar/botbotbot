// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bot_setup.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BotSetup {


/// Create a copy of BotSetup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BotSetupCopyWith<BotSetup> get copyWith => _$BotSetupCopyWithImpl<BotSetup>(this as BotSetup, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BotSetup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BotSetup&&(identical(other.bot, _this.bot) || other.bot == _this.bot)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.model, _this.model) || other.model == _this.model)&&const DeepCollectionEquality().equals(other.toolsets, _this.toolsets)&&(identical(other.messageOtherBots, _this.messageOtherBots) || other.messageOtherBots == _this.messageOtherBots)&&(identical(other.counts, _this.counts) || other.counts == _this.counts)&&(identical(other.skillsOn, _this.skillsOn) || other.skillsOn == _this.skillsOn)&&(identical(other.mcpServers, _this.mcpServers) || other.mcpServers == _this.mcpServers)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as BotSetup;
  return Object.hash(runtimeType,_this.bot,_this.description,_this.model,const DeepCollectionEquality().hash(_this.toolsets),_this.messageOtherBots,_this.counts,_this.skillsOn,_this.mcpServers,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as BotSetup;
  return 'BotSetup(bot: ${_this.bot}, description: ${_this.description}, model: ${_this.model}, toolsets: ${_this.toolsets}, messageOtherBots: ${_this.messageOtherBots}, counts: ${_this.counts}, skillsOn: ${_this.skillsOn}, mcpServers: ${_this.mcpServers}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $BotSetupCopyWith<$Res>  {
  factory $BotSetupCopyWith(BotSetup value, $Res Function(BotSetup) _then) = _$BotSetupCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) Bot bot,@JsonKey(required: true, disallowNullValue: true) String description,@JsonKey(required: true, disallowNullValue: true) BotModelInfo model,@JsonKey(required: true, disallowNullValue: true) List<BotTool> toolsets,@JsonKey(required: true, disallowNullValue: true) bool messageOtherBots,@JsonKey(required: true, disallowNullValue: true) BotCounts counts,@JsonKey(required: true, disallowNullValue: true, fromJson: BotSetup._read_skillsOn, toJson: BotSetup._write_skillsOn) int skillsOn,@JsonKey(required: true, disallowNullValue: true, fromJson: BotSetup._read_mcpServers, toJson: BotSetup._write_mcpServers) int mcpServers,@JsonKey(readValue: BotSetup._extras, fromJson: BotSetup._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$BotCopyWith<$Res> get bot;$BotModelInfoCopyWith<$Res> get model;$BotCountsCopyWith<$Res> get counts;

}
/// @nodoc
class _$BotSetupCopyWithImpl<$Res>
    implements $BotSetupCopyWith<$Res> {
  _$BotSetupCopyWithImpl(this._self, this._then);

  final BotSetup _self;
  final $Res Function(BotSetup) _then;

/// Create a copy of BotSetup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bot = null,Object? description = null,Object? model = null,Object? toolsets = null,Object? messageOtherBots = null,Object? counts = null,Object? skillsOn = null,Object? mcpServers = null,Object? additionalProperties = null,}) {
  return _then(BotSetup(
bot: null == bot ? _self.bot : bot // ignore: cast_nullable_to_non_nullable
as Bot,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as BotModelInfo,toolsets: null == toolsets ? _self.toolsets : toolsets // ignore: cast_nullable_to_non_nullable
as List<BotTool>,messageOtherBots: null == messageOtherBots ? _self.messageOtherBots : messageOtherBots // ignore: cast_nullable_to_non_nullable
as bool,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as BotCounts,skillsOn: null == skillsOn ? _self.skillsOn : skillsOn // ignore: cast_nullable_to_non_nullable
as int,mcpServers: null == mcpServers ? _self.mcpServers : mcpServers // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of BotSetup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BotCopyWith<$Res> get bot {
  
  return $BotCopyWith<$Res>(_self.bot, (value) {
    return _then(_self.copyWith(bot: value));
  });
}/// Create a copy of BotSetup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BotModelInfoCopyWith<$Res> get model {
  
  return $BotModelInfoCopyWith<$Res>(_self.model, (value) {
    return _then(_self.copyWith(model: value));
  });
}/// Create a copy of BotSetup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BotCountsCopyWith<$Res> get counts {
  
  return $BotCountsCopyWith<$Res>(_self.counts, (value) {
    return _then(_self.copyWith(counts: value));
  });
}
}


/// Adds pattern-matching-related methods to [BotSetup].
extension BotSetupPatterns on BotSetup {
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
