#!/usr/bin/env node
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const testDir = dirname(fileURLToPath(import.meta.url));
const extensionPath = resolve(testDir, '../extensions/ai-eos-context.ts');
const source = readFileSync(extensionPath, 'utf8');
const extension = await import(extensionPath);

assert.equal(typeof extension.normalizeMemoryCheckpoint, 'function',
  'AI-EOS extension should export normalizeMemoryCheckpoint');

const workDefaults = extension.normalizeMemoryCheckpoint(
  { title: 'Title', task: 'Task', context: 'Context' },
  { PI_ENV: 'work', PI_CLIENT: 'PAEKMA01', PI_PROJECT: 'medallia-compaction' },
);
assert.deepEqual(workDefaults, {
  title: 'Title',
  task: 'Task',
  context: 'Context',
  tag: 'Work',
  client: 'PAEKMA01',
  project: 'medallia-compaction',
});

const personalDefaults = extension.normalizeMemoryCheckpoint(
  { title: 'Title', task: 'Task', context: 'Context' },
  { PI_ENV: 'personal', PI_CLIENT: '', PI_PROJECT: '' },
);
assert.deepEqual(personalDefaults, {
  title: 'Title',
  task: 'Task',
  context: 'Context',
  tag: 'Personal',
});

const fallbackDefaults = extension.normalizeMemoryCheckpoint(
  { title: 'Title', task: 'Task', context: 'Context' },
  { PI_ENV: 'unknown', PI_CLIENT: '', PI_PROJECT: '' },
);
assert.deepEqual(fallbackDefaults, {
  title: 'Title',
  task: 'Task',
  context: 'Context',
  tag: 'Personal',
});

const explicitValues = extension.normalizeMemoryCheckpoint(
  { title: 'Title', task: 'Task', context: 'Context', tag: 'Personal', client: 'OIC', project: 'beta-readiness' },
  { PI_ENV: 'work', PI_CLIENT: 'Cisco', PI_PROJECT: 'other-project' },
);
assert.deepEqual(explicitValues, {
  title: 'Title',
  task: 'Task',
  context: 'Context',
  tag: 'Personal',
  client: 'OIC',
  project: 'beta-readiness',
});

const rendered = extension.renderMemoryCheckpoint(workDefaults);
assert.match(rendered, /- Tag: Work[\s\S]*- Client: PAEKMA01[\s\S]*- Project: medallia-compaction/,
  'checkpoint rendering should include Tag, Client, and Project in order');

const renderedWithoutTag = extension.renderMemoryCheckpoint({ title: 'Title', task: 'Task', context: 'Context' });
assert.match(renderedWithoutTag, /^## Title\n\n- Tag: Personal\n/,
  'checkpoint rendering should retain the Personal fallback when tag is omitted');

assert.match(source, /registerTool\s*\(\s*{[\s\S]*name:\s*["']ai_eos_memory_checkpoint["']/,
  'AI-EOS extension should register ai_eos_memory_checkpoint tool');
assert.match(source, /pi\.on\(["']agent_settled["']/,
  'AI-EOS extension should hook agent_settled to check for missing checkpoints');
assert.match(source, /pi\.on\(["']tool_call["']/,
  'AI-EOS extension should observe tool calls to detect mutations and checkpoint calls');
assert.match(source, /appendMemoryCheckpoint/,
  'AI-EOS extension should append structured entries to dated memory files');
assert.match(source, /ai-eos-checkpoint-status/,
  'AI-EOS extension should expose a status command for checkpoint state');

console.log('AI-EOS checkpointing extension structure verified');
