// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reader_settings_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReaderSettingsState {

 double get fontScale; double get lineHeight;
/// Create a copy of ReaderSettingsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReaderSettingsStateCopyWith<ReaderSettingsState> get copyWith => _$ReaderSettingsStateCopyWithImpl<ReaderSettingsState>(this as ReaderSettingsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReaderSettingsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReaderSettingsState&&(identical(other.fontScale, _this.fontScale) || other.fontScale == _this.fontScale)&&(identical(other.lineHeight, _this.lineHeight) || other.lineHeight == _this.lineHeight));
}


@override
int get hashCode {
  final _this = this as ReaderSettingsState;
  return Object.hash(runtimeType,_this.fontScale,_this.lineHeight);
}

@override
String toString() {
  final _this = this as ReaderSettingsState;
  return 'ReaderSettingsState(fontScale: ${_this.fontScale}, lineHeight: ${_this.lineHeight})';
}


}

/// @nodoc
abstract mixin class $ReaderSettingsStateCopyWith<$Res>  {
  factory $ReaderSettingsStateCopyWith(ReaderSettingsState value, $Res Function(ReaderSettingsState) _then) = _$ReaderSettingsStateCopyWithImpl;
@useResult
$Res call({
 double fontScale, double lineHeight
});




}
/// @nodoc
class _$ReaderSettingsStateCopyWithImpl<$Res>
    implements $ReaderSettingsStateCopyWith<$Res> {
  _$ReaderSettingsStateCopyWithImpl(this._self, this._then);

  final ReaderSettingsState _self;
  final $Res Function(ReaderSettingsState) _then;

/// Create a copy of ReaderSettingsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fontScale = null,Object? lineHeight = null,}) {
  return _then(ReaderSettingsState(
fontScale: null == fontScale ? _self.fontScale : fontScale // ignore: cast_nullable_to_non_nullable
as double,lineHeight: null == lineHeight ? _self.lineHeight : lineHeight // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [ReaderSettingsState].
extension ReaderSettingsStatePatterns on ReaderSettingsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReaderSettingsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReaderSettingsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReaderSettingsState value)  $default,){
final _that = this;
switch (_that) {
case _ReaderSettingsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReaderSettingsState value)?  $default,){
final _that = this;
switch (_that) {
case _ReaderSettingsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double fontScale,  double lineHeight)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReaderSettingsState() when $default != null:
return $default(_that.fontScale,_that.lineHeight);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double fontScale,  double lineHeight)  $default,) {final _that = this;
switch (_that) {
case _ReaderSettingsState():
return $default(_that.fontScale,_that.lineHeight);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double fontScale,  double lineHeight)?  $default,) {final _that = this;
switch (_that) {
case _ReaderSettingsState() when $default != null:
return $default(_that.fontScale,_that.lineHeight);case _:
  return null;

}
}

}

/// @nodoc


class _ReaderSettingsState implements ReaderSettingsState {
  const _ReaderSettingsState({this.fontScale = 1.0, this.lineHeight = 2.2});
  

@override@JsonKey() final  double fontScale;
@override@JsonKey() final  double lineHeight;

/// Create a copy of ReaderSettingsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReaderSettingsStateCopyWith<_ReaderSettingsState> get copyWith => __$ReaderSettingsStateCopyWithImpl<_ReaderSettingsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReaderSettingsState&&(identical(other.fontScale, fontScale) || other.fontScale == fontScale)&&(identical(other.lineHeight, lineHeight) || other.lineHeight == lineHeight));
}


@override
int get hashCode {
    return Object.hash(runtimeType,fontScale,lineHeight);
}

@override
String toString() {
    return 'ReaderSettingsState(fontScale: $fontScale, lineHeight: $lineHeight)';
}


}

/// @nodoc
abstract mixin class _$ReaderSettingsStateCopyWith<$Res> implements $ReaderSettingsStateCopyWith<$Res> {
  factory _$ReaderSettingsStateCopyWith(_ReaderSettingsState value, $Res Function(_ReaderSettingsState) _then) = __$ReaderSettingsStateCopyWithImpl;
@override @useResult
$Res call({
 double fontScale, double lineHeight
});




}
/// @nodoc
class __$ReaderSettingsStateCopyWithImpl<$Res>
    implements _$ReaderSettingsStateCopyWith<$Res> {
  __$ReaderSettingsStateCopyWithImpl(this._self, this._then);

  final _ReaderSettingsState _self;
  final $Res Function(_ReaderSettingsState) _then;

/// Create a copy of ReaderSettingsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fontScale = null,Object? lineHeight = null,}) {
  return _then(_ReaderSettingsState(
fontScale: null == fontScale ? _self.fontScale : fontScale // ignore: cast_nullable_to_non_nullable
as double,lineHeight: null == lineHeight ? _self.lineHeight : lineHeight // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
