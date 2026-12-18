/// User-facing strings for the v2 check-ins timeline and its filter sheet.
abstract final class ProgressStrings {
  static const back = 'Back';
  static const reminderSettings = 'Reminder settings';
  static const frontView = 'Front view';
  static String poseView(String pose) => '$pose view';
  static const noPhoto = 'No photo';
  static const timeline = 'Timeline';
  static String countOf(int shown, int total) => shown == total
      ? '$total ${total == 1 ? 'check-in' : 'check-ins'}'
      : '$shown of $total ${total == 1 ? 'check-in' : 'check-ins'}';
  static String photoCaption(String date, String? weight) =>
      weight == null ? date : '$date · $weight';
  static String nextIn(int days) => switch (days) {
    <= 0 => 'Next check-in is today.',
    1 => 'Next check-in in 1 day.',
    _ => 'Next check-in in $days days.',
  };
  static String reminderOn(String cadence) => ' $cadence reminder is on.';
  static const monthly = 'Monthly';
  static const everyTwoWeeks = 'Two-week';
  static const everyThreeMonths = 'Three-month';

  // Row summaries.
  static const fourViewSet = 'Four-view photo set';
  static String posePhoto(String pose) => '$pose photo';
  static String photos(int count) => '$count photos';
  static String withVideo(String photos) => '$photos and video';
  static const video = 'Video';

  // Filter chips and summary.
  static const type = 'Type';
  static const view = 'View';
  static const date = 'Date';
  static const all = 'All';
  static const photosOption = 'Photos';
  static const videosOption = 'Videos';
  static const mixedOption = 'Photos and video';
  static String range(String from, String to) => '$from – $to';
  static String showing(String subject, String? range) =>
      range == null ? 'Showing $subject' : 'Showing $subject from $range';
  static String rangeWords(String from, String to) => '$from to $to';
  static String posePhotos(String pose) => '${pose.toLowerCase()} photos';
  static const allCheckIns = 'all check-ins';
  static const photoCheckIns = 'check-ins with photos';
  static const videoCheckIns = 'check-ins with video';
  static const mixedCheckIns = 'check-ins with photos and video';
  static const clearFilters = 'Clear filters';
  static const theStart = 'the start';
  static const today = 'today';

  // Filter sheet.
  static const filters = 'Filters';
  static const filtersSubtitle =
      'Narrow your timeline by media, view and date.';
  static const mediaType = 'Media type';
  static const dateRange = 'Date range';
  static const last30Days = 'Last 30 days';
  static const last3Months = 'Last 3 months';
  static const thisYear = 'This year';
  static const allTime = 'All time';
  static const from = 'From';
  static const to = 'To';
  static const anyDate = 'Any';
  static String showCount(int count) =>
      count == 1 ? 'Show 1 check-in' : 'Show $count check-ins';
  static const close = 'Close';
}
