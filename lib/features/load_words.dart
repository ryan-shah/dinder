import 'package:dinder/domain/session.dart';

/// What to tell people when places can't be loaded. Only promises that waiting helps when it does.
({String title, String message}) loadWords(
  LoadProblem problem,
) => switch (problem) {
  LoadProblem.dailyLimit => (
    title: 'Kitchen’s closed',
    message:
        'We’ve hit today’s limit for looking up places. Come back tomorrow '
        'and we’ll be open again.',
  ),
  LoadProblem.busy => (
    title: 'The kitchen’s slammed',
    message:
        'Too many people are looking up places right now. Give it a minute, '
        'then try again.',
  ),
  LoadProblem.unavailable => (
    title: 'The kitchen’s stuck',
    message: 'We couldn’t load your places. Check your connection.',
  ),
};
