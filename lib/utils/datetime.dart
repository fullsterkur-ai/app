String formatDate(DateTime datetime) {
  return datetime.toLocal().toString().split(' ').first;
}
