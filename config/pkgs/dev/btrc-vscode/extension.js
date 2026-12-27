'use strict';

const cp = require('child_process');
const vscode = require('vscode');

function toolPath() {
  return vscode.workspace.getConfiguration('btrc').get('path', 'btrc-build');
}

function activate(context) {
  context.subscriptions.push(
    vscode.languages.registerDocumentFormattingEditProvider('btrc', {
      provideDocumentFormattingEdits(document) {
        return new Promise((resolve) => {
          const child = cp.spawn(toolPath(), ['fmt', '--stdin'], {
            cwd: vscode.workspace.workspaceFolders?.[0]?.uri.fsPath,
          });
          let out = '';
          child.stdout.on('data', (chunk) => { out += chunk.toString('utf8'); });
          child.on('error', () => resolve([]));
          child.on('close', (code) => {
            if (code !== 0 || out.length === 0) {
              resolve([]);
              return;
            }
            const last = document.lineAt(document.lineCount - 1);
            const full = new vscode.Range(0, 0, last.lineNumber, last.text.length);
            resolve([vscode.TextEdit.replace(full, out)]);
          });
          child.stdin.end(document.getText(), 'utf8');
        });
      },
    }),
    vscode.debug.registerDebugAdapterDescriptorFactory('btrc', {
      createDebugAdapterDescriptor() {
        return new vscode.DebugAdapterExecutable('btrc-editor', ['dap']);
      },
    }),
  );
}

function deactivate() {}

module.exports = { activate, deactivate };
