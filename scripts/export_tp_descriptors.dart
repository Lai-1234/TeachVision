import 'dart:convert';
import 'dart:io';
import '../frontend/lib/features/mastery/tp_curriculum.dart';
void main() { File('backend/tp_descriptors.json').writeAsStringSync(jsonEncode([for(final t in tpTopics) {'topic':t.code,'reference':t.reference,'en':[for(var level=1;level<=6;level++) t.descriptor(level,'en')], 'ms':[for(var level=1;level<=6;level++) t.descriptor(level,'ms')]}])); }
