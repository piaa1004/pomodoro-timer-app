class SubTask {
  String title;
  bool isCompleted;

  SubTask({required this.title, this.isCompleted = false});

  // ================================
  // 저장할 수 있는 형태로 변환
  // ================================
  Map<String, dynamic> toJson() {
    return {'title': title, 'isCompleted': isCompleted};
  }

  // ================================
  // 저장된 데이터를 다시 SubTask로 복원
  // ================================
  factory SubTask.fromJson(Map<String, dynamic> json) {
    return SubTask(
      title: json['title'] as String? ?? '',
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }
}
