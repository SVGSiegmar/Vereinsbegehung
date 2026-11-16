import 'dart:io';

Future<void> main() async {
  stdout.writeln(Platform.environment['PATH']);
  final where = await Process.run('where.exe', ['git']);
  stdout.writeln('where exit ${where.exitCode}');
  stdout.write(where.stdout);
  stderr.write(where.stderr);
  final git = await Process.run('git', ['--version']);
  stdout.writeln('git exit ${git.exitCode}');
  stdout.write(git.stdout);
  stderr.write(git.stderr);
}
