import 'package:flutter/widgets.dart';

class TaskData {
  final int? id;
  final String title, course, deadline, priority;
  final bool isCompleted;
  const TaskData(this.title, this.course, this.deadline, this.priority, {this.id, this.isCompleted = false});
}

class ClassData {
  final int? id;
  final String start, end, title, room, lecturer;
  const ClassData(this.start, this.end, this.title, this.room, this.lecturer, {this.id});
}

class TransactionData {
  final int? id;
  final String title, date, amount;
  final bool isIncome;
  final IconData icon;
  const TransactionData(this.title, this.date, this.amount, this.isIncome, this.icon, {this.id});
}
