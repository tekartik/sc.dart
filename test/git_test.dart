// ignore_for_file: avoid_print

@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:path/path.dart';
import 'package:process_run/cmd_run.dart';
import 'package:process_run/shell_run.dart';
import 'package:tekartik_common_utils/common_utils_import.dart';
import 'package:tekartik_sc/git.dart';
import 'package:tekartik_sc/src/scpath.dart' show isGitPathAndScSupported;

import 'io_test_common.dart';

Future main() async {
  //useVMConfiguration();
  final testIsGitSupported = isGitSupportedSync;
  group('Git', () {
    group('supported', () {
      test('check', () async {
        expect(checkGitSupportedSync(), testIsGitSupported);
        expect(await checkGitSupported(), testIsGitSupported);
      });
      test(
        'missing',
        () {},
        skip: testIsGitSupported ? false : 'Git (Mercurial) not supported',
      );
    });

    if (testIsGitSupported) {
      test('path', () {
        var giPath = GitPath('.');
        expect(giPath.path, '.');
      });

      test('isGitSupported', () async {
        expect(await isGitSupported, testIsGitSupported);
      });

      test('version', () async {
        if (testIsGitSupported) {
          final result = await runCmd(gitVersionCmd());
          // git version 1.9.1
          expect(result.stdout.toString().startsWith('git version'), isTrue);
        }
      });

      test('findGitTopLevelPath', () async {
        var topGitDir = '.';
        try {
          // Keep the code in case we add a package subdir.
          topGitDir = join('.');
        } catch (e) {
          // ignore: avoid_catches_without_on_clauses
          print('Ignored git local error $e');
        }
        if (await isGitTopLevelPath(topGitDir)) {
          expect(
            await findGitTopLevelPath('.'),
            normalize(absolute(topGitDir)),
          );
        }
      });

      test('isGitPathAndScSupported', () async {
        expect(await isGitPathAndScSupported('example'), isFalse);
        expect(await isGitPathAndScSupported('.'), isTrue);
      });

      /*
    test('isGitTopLevelPath', () async {
      print(Platform.script);
      //await new Completer().future;
      expect(await isGitTopLevelPath(scriptDirPath), isFalse);
      expect(await isGitTopLevelPath(dirname(scriptDirPath)), isTrue, reason: dirname(scriptDirPath));
    });
    */

      test('isGitRepository1', () async {
        expect(
          await isGitRepository(
            'https://github.com/alextekartik/tekartik_io_tools.dart',
          ),
          isTrue,
        );
      });

      test('isGitRepository2', () async {
        expect(
          await isGitRepository(
            'https://github.com/alextekartik/tekartik_io_tools.dart_NO',
          ),
          isFalse,
        );
      });

      test('isGitRepository3', () async {
        try {
          expect(
            await isGitRepository(
              'https://bitbucket.org/alextk/public_git_test',
            ),
            isTrue,
          );
        } on TestFailure catch (e) {
          await Shell().run(
            'git ls-remote --exit-code -h https://bitbucket.org/alextk/public_git_test',
          );
          print('previous error $e');
          rethrow;
        }
      });

      // Skipped since 2020-08-29 asking for credentials with hg shutdown
      test('isGitRepository4', () async {
        expect(
          await isGitRepository(
            'https://bitbucket.org/alextk/public_hg_test',
            verbose: true,
          ),
          isFalse,
        );
      }, skip: true);

      group('bitbucket.org', () {
        test('bbGitProject', () async {
          if (testIsGitSupported) {
            final outPath = clearOutTestPath('git/bb_git_project');
            expect(await (isGitTopLevelPath(outPath)), isFalse);
            var prj = GitProject(
              'https://bitbucket.org/alextk/public_git_test',
              path: outPath,
            );
            await runCmd(prj.cloneCmd(depth: 1));
            expect(await (isGitTopLevelPath(outPath)), isTrue);
            var statusResult = await prj.status();
            expect(statusResult.nothingToCommit, true);
            expect(statusResult.branchIsAhead, false);

            final tempFile = File(join(prj.path, 'temp_file.txt'));
            await tempFile.writeAsString('echo', flush: true);
            statusResult = await prj.status();
            expect(statusResult.nothingToCommit, false);
            expect(statusResult.branchIsAhead, false);

            await runCmd(prj.addCmd(pathspec: '.'));
            final commitResult = await runCmd(prj.commitCmd('test'));
            // Needed to travis
            if (commitResult.exitCode == 0) {
              statusResult = await prj.status();
              expect(
                statusResult.nothingToCommit,
                true,
                reason: processResultToDebugString(statusResult.runResult),
              );
            }
            // not supported for empty repository
            //expect(statusResult.branchIsAhead, true);
          }
        });
      });

      group('github.com', () {
        test('GitProject', () async {
          if (testIsGitSupported) {
            final outPath = clearOutTestPath('git/github/git_project');
            expect(await (isGitTopLevelPath(outPath)), isFalse);
            var prj = GitProject(
              'https://github.com/alextekartik/data_test.git',
              path: outPath,
            );
            await runCmd(prj.cloneCmd());
            expect(await (isGitTopLevelPath(outPath)), isTrue);
            var statusResult = await prj.status();
            expect(statusResult.nothingToCommit, true);
            expect(statusResult.branchIsAhead, false);

            final tempFile = File(join(prj.path, 'temp_file.txt'));
            await tempFile.writeAsString('echo', flush: true);
            statusResult = await prj.status();
            expect(statusResult.nothingToCommit, false);
            expect(statusResult.branchIsAhead, false);

            await runCmd(prj.addCmd(pathspec: '.'));
            final commitResult = await runCmd(prj.commitCmd('test'));
            // Needed to travis
            if (commitResult.exitCode == 0) {
              statusResult = await prj.status();
              expect(
                statusResult.nothingToCommit,
                true,
                reason: processResultToDebugString(statusResult.runResult),
              );
              expect(statusResult.branchIsAhead, true);
            }
          }
        });
      });

      group('gitlab.com', () {
        test('GitProject', () async {
          if (testIsGitSupported) {
            final outPath = clearOutTestPath('git/gitlab/git_project');
            expect(await (isGitTopLevelPath(outPath)), isFalse);
            var prj = GitProject(
              'https://gitlab.com/tkexp/branch_exp.git',
              path: outPath,
            );
            await runCmd(prj.cloneCmd());
            expect(await (isGitTopLevelPath(outPath)), isTrue);
            var statusResult = await prj.status();
            expect(statusResult.nothingToCommit, true);
            expect(statusResult.branchIsAhead, false);

            final tempFile = File(join(prj.path, 'temp_file.txt'));
            await tempFile.writeAsString('echo', flush: true);
            statusResult = await prj.status();
            expect(statusResult.nothingToCommit, false);
            expect(statusResult.branchIsAhead, false);

            await runCmd(prj.addCmd(pathspec: '.'));
            final commitResult = await runCmd(prj.commitCmd('test'));
            // Needed to travis
            if (commitResult.exitCode == 0) {
              statusResult = await prj.status();
              expect(
                statusResult.nothingToCommit,
                true,
                reason: processResultToDebugString(statusResult.runResult),
              );
              expect(statusResult.branchIsAhead, true);
            }
          }
        });

        test('branches', () async {
          var gitPath = GitPath('.');
          var branches = await gitPath.getBranches();
          expect(branches, isNotEmpty);
          var currentBranch = await gitPath.getCurrentBranch();
          expect(branches, contains(currentBranch));
        });
      });
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
  test('gitUrlGetHostname', () {
    expect(gitUrlGetHostname('git@github.com:xxxxx/xx.dart.git'), 'github.com');
    expect(gitUrlGetHostname('git@gitlab.com:xxxxx/xx.dart.git'), 'gitlab.com');
    expect(
      gitUrlGetHostname('https://gitlab.com/xxxxx/exp.dart'),
      'gitlab.com',
    );
  });
  test('gitUrlToHttpsUri', () {
    expect(
      gitUrlToHttpsUri('git@github.com:tekartik/sc.dart.git'),
      Uri.parse('https://github.com/tekartik/sc.dart.git'),
    );
    expect(
      gitUrlToHttpsUri('https://github.com/tekartik/sc.dart'),
      Uri.parse('https://github.com/tekartik/sc.dart'),
    );

    expect(
      gitUrlToHttpsUri('git@github.com:xxxxx/xx.dart.git'),
      Uri.parse('https://github.com/xxxxx/xx.dart.git'),
    );

    expect(
      gitUrlToHttpsUri('https://gitlab.com/xxxxx/exp.dart'),
      Uri.parse('https://gitlab.com/xxxxx/exp.dart'),
    );
    expect(
      gitUrlToHttpsUri('git@ssh.bitbucket.org:tka2k/sprite_winter.git'),
      Uri.parse('https://bitbucket.org/tka2k/sprite_winter.git'),
    );
    expect(
      gitUrlGetHostname('git@ssh.bitbucket.org:tka2k/sprite_winter.git'),
      'bitbucket.org',
    );
  });
}
