mixin LabeledEnum on Enum {
  String get label;
}

extension LabeledEnumValues<T extends LabeledEnum> on Iterable<T> {
  List<String> get labels => map((e) => e.label).toList();

  T fromLabel(String label) => firstWhere((e) => e.label == label);
}
