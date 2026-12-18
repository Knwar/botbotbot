// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'file_upload.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FileUpload _$FileUploadFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['name', 'data'],
    requiredKeys: const ['name', 'data'],
    disallowNullValues: const ['name', 'data'],
  );
  return FileUpload(name: json['name'] as String, data: json['data'] as String);
}

Map<String, dynamic> _$FileUploadToJson(FileUpload instance) =>
    <String, dynamic>{'name': instance.name, 'data': instance.data};
