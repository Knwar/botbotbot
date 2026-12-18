// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'uploaded_file.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UploadedFile _$UploadedFileFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['path', 'name', 'size'],
    requiredKeys: const ['path', 'name', 'size'],
    disallowNullValues: const ['path', 'name', 'size'],
  );
  return UploadedFile(
    path: json['path'] as String,
    name: json['name'] as String,
    size: UploadedFile._read_size(json['size']),
  );
}

Map<String, dynamic> _$UploadedFileToJson(UploadedFile instance) =>
    <String, dynamic>{
      'path': instance.path,
      'name': instance.name,
      'size': ?UploadedFile._write_size(instance.size),
    };
