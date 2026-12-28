import 'package:flutter/widgets.dart';

class TaskData {
  final String title, course, deadline, priority;
  const TaskData(this.title, this.course, this.deadline, this.priority);
}

class ClassData {
  final String start, end, title, room, lecturer;
  const ClassData(this.start, this.end, this.title, this.room, this.lecturer);
}

class TransactionData {
  final String title, date, amount;
  final bool isIncome;
  final IconData icon;
  const TransactionData(this.title, this.date, this.amount, this.isIncome, this.icon);
}