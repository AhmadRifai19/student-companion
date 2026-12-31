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
  /// Indeks hari 0–6 (0 = Senin … 6 = Minggu), dipakai untuk filter jadwal.
  final int day;
  const ClassData(this.start, this.end, this.title, this.room, this.lecturer, {this.id, this.day = 0});
}

class TransactionData {
  final int? id;
  final String title, date, amount;
  final bool isIncome;
  final IconData icon;
  final String category;
  /// URL foto bukti transaksi (Supabase Storage), null jika tidak ada.
  final String? receiptUrl;
  TransactionData(this.title, this.date, this.amount, this.isIncome, this.icon, {this.id, this.category = 'Lainnya', this.receiptUrl});
}

class ProfileData {
  final int? id;
  final String displayName;
  const ProfileData({this.id, required this.displayName});
}

class BudgetData {
  final int? id;
  final String category;
  final int amount;
  final String color;
  const BudgetData({this.id, required this.category, required this.amount, this.color = '#2D6A4F'});
}
