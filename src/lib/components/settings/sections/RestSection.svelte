<script lang="ts">
  import { settings } from '$lib/stores/settings';
  import { previewRestReminder, setSetting } from '$lib/ipc';
  import SettingsToggle from '$lib/components/settings/SettingsToggle.svelte';
  import * as m from '$paraglide/messages.js';

  const DEFAULT_SKIP_PHRASE = '我将在5分钟后休息';
  let messageLine1 = $state('');
  let messageLine2 = $state('');
  let skipPhrase = $state($settings.rest_reminder_skip_phrase);
  let previewing = $state(false);

  $effect(() => {
    const lines = $settings.rest_reminder_message.replace(/\r/g, '').split('\n').slice(0, 2);
    messageLine1 = lines[0] ?? '';
    messageLine2 = lines[1] ?? '';
    skipPhrase = $settings.rest_reminder_skip_phrase;
  });

  async function toggle(key: string, current: boolean) {
    const updated = await setSetting(key, current ? 'false' : 'true');
    settings.set(updated);
  }

  async function saveNumber(key: string, raw: number, min: number, max: number) {
    const value = Math.min(max, Math.max(min, Math.round(raw || min)));
    const updated = await setSetting(key, String(value));
    settings.set(updated);
  }

  async function saveMessage() {
    const clean = (value: string) => value.replace(/[\r\n]+/g, ' ').trim();
    const lines = [clean(messageLine1), clean(messageLine2)].filter(Boolean);
    const value = lines.join('\n') || m.rest_default_message();
    const savedLines = value.split('\n').slice(0, 2);
    messageLine1 = savedLines[0] ?? '';
    messageLine2 = savedLines[1] ?? '';
    if (value === $settings.rest_reminder_message) return;
    const updated = await setSetting('rest_reminder_message', value);
    settings.set(updated);
  }

  async function saveSkipPhrase() {
    const value = skipPhrase.replace(/[\r\n]+/g, ' ').trim() || DEFAULT_SKIP_PHRASE;
    skipPhrase = value;
    if (value === $settings.rest_reminder_skip_phrase) return;
    const updated = await setSetting('rest_reminder_skip_phrase', value);
    settings.set(updated);
  }

  async function preview() {
    if (previewing) return;
    await saveMessage();
    previewing = true;
    try {
      await previewRestReminder();
    } finally {
      previewing = false;
    }
  }
</script>

<div class="section">
  <div class="group-heading">{m.rest_group_schedule()}</div>

  <SettingsToggle
    label={m.rest_toggle_enabled()}
    description={m.rest_toggle_enabled_desc()}
    checked={$settings.rest_reminder_enabled}
    onclick={() => toggle('rest_reminder_enabled', $settings.rest_reminder_enabled)}
  />

  <div class="fields" class:disabled={!$settings.rest_reminder_enabled}>
    <label class="field-row">
      <span class="field-meta">
        <span class="label">{m.rest_interval()}</span>
        <span class="desc">{m.rest_interval_desc()}</span>
      </span>
      <span class="number-control">
        <input
          type="number"
          min="1"
          max="240"
          value={Math.round($settings.rest_reminder_interval_secs / 60)}
          onchange={(event) =>
            saveNumber(
              'rest_reminder_interval_secs',
              (event.currentTarget as HTMLInputElement).valueAsNumber * 60,
              60,
              240 * 60
            )}
        />
        <span>{m.rest_minutes()}</span>
      </span>
    </label>

    <label class="field-row">
      <span class="field-meta">
        <span class="label">{m.rest_duration()}</span>
        <span class="desc">{m.rest_duration_desc()}</span>
      </span>
      <span class="number-control">
        <input
          type="number"
          min="5"
          max="900"
          value={$settings.rest_reminder_duration_secs}
          onchange={(event) =>
            saveNumber(
              'rest_reminder_duration_secs',
              (event.currentTarget as HTMLInputElement).valueAsNumber,
              5,
              900
            )}
        />
        <span>{m.rest_seconds()}</span>
      </span>
    </label>
  </div>

  <div class="group-heading">{m.rest_group_pause_protection()}</div>

  <div class="fields" class:disabled={!$settings.rest_reminder_enabled}>
    <label class="field-row">
      <span class="field-meta">
        <span class="label">{m.rest_pause_warning_interval()}</span>
        <span class="desc">{m.rest_pause_warning_interval_desc()}</span>
      </span>
      <span class="number-control">
        <input
          type="number"
          min="1"
          max="240"
          value={Math.round($settings.rest_reminder_pause_warning_secs / 60)}
          onchange={(event) =>
            saveNumber(
              'rest_reminder_pause_warning_secs',
              (event.currentTarget as HTMLInputElement).valueAsNumber * 60,
              60,
              240 * 60
            )}
        />
        <span>{m.rest_minutes()}</span>
      </span>
    </label>
  </div>

  <div class="group-heading">{m.rest_group_overlay()}</div>

  <div class="message-row" class:disabled={!$settings.rest_reminder_enabled}>
    <span class="label">{m.rest_message()}</span>
    <span class="desc">{m.rest_message_desc()}</span>
    <label class="line-field" for="rest-message-line-1">
      <span>{m.rest_message_line_1()}</span>
      <input
        id="rest-message-line-1"
        class="text-input"
        type="text"
        maxlength="120"
        bind:value={messageLine1}
        onblur={saveMessage}
      />
    </label>
    <label class="line-field" for="rest-message-line-2">
      <span>{m.rest_message_line_2()}</span>
      <input
        id="rest-message-line-2"
        class="text-input"
        type="text"
        maxlength="120"
        bind:value={messageLine2}
        onblur={saveMessage}
      />
    </label>
  </div>

  <label class="field-row" class:disabled={!$settings.rest_reminder_enabled}>
    <span class="field-meta">
      <span class="label">{m.rest_font_size()}</span>
      <span class="desc">{m.rest_font_size_desc()}</span>
    </span>
    <span class="number-control">
      <input
        type="number"
        min="16"
        max="160"
        value={$settings.rest_reminder_font_size}
        onchange={(event) =>
          saveNumber(
            'rest_reminder_font_size',
            (event.currentTarget as HTMLInputElement).valueAsNumber,
            16,
            160
          )}
      />
      <span>px</span>
    </span>
  </label>

  <div class="message-row" class:disabled={!$settings.rest_reminder_enabled}>
    <label for="rest-skip-phrase" class="label">{m.rest_skip_phrase()}</label>
    <span class="desc">{m.rest_skip_phrase_desc()}</span>
    <input
      id="rest-skip-phrase"
      class="text-input"
      type="text"
      maxlength="120"
      bind:value={skipPhrase}
      onblur={saveSkipPhrase}
      onkeydown={(event) => {
        if (event.key === 'Enter') {
          event.preventDefault();
          void saveSkipPhrase();
          (event.currentTarget as HTMLInputElement).blur();
        }
      }}
    />
  </div>

  <SettingsToggle
    label={m.rest_toggle_skip()}
    description={m.rest_toggle_skip_desc()}
    checked={$settings.rest_reminder_allow_skip}
    onclick={() => toggle('rest_reminder_allow_skip', $settings.rest_reminder_allow_skip)}
  />

  <div class="preview-row">
    <p>{m.rest_pomodoro_desc()}</p>
    <button onclick={preview} disabled={previewing}>{m.rest_preview()}</button>
  </div>
</div>

<style>
  .section {
    display: flex;
    flex-direction: column;
  }

  .group-heading {
    padding: 16px 20px 6px;
    color: var(--color-foreground-darker, var(--color-foreground));
    font-size: 0.68rem;
    font-weight: 600;
    letter-spacing: 0.1em;
    text-transform: uppercase;
    opacity: 0.6;
  }

  .fields,
  .message-row {
    transition: opacity 0.15s;
  }

  .disabled {
    opacity: 0.4;
    pointer-events: none;
  }

  .field-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 18px;
    padding: 12px 20px;
    border-bottom: 1px solid var(--color-separator);
  }

  .field-meta {
    display: flex;
    min-width: 0;
    flex-direction: column;
    gap: 2px;
  }

  .label {
    color: var(--color-foreground);
    font-size: 0.85rem;
    letter-spacing: 0.02em;
  }

  .desc {
    color: var(--color-foreground-darker, var(--color-foreground));
    font-size: 0.72rem;
    letter-spacing: 0.02em;
    opacity: 0.7;
  }

  .number-control {
    display: flex;
    flex-shrink: 0;
    align-items: center;
    gap: 7px;
    color: var(--color-foreground-darker, var(--color-foreground));
    font-size: 0.72rem;
  }

  input {
    border: 1px solid color-mix(in oklch, var(--color-foreground) 20%, transparent);
    border-radius: 4px;
    outline: none;
    background: var(--color-hover);
    color: var(--color-foreground);
    font: inherit;
  }

  input {
    width: 72px;
    padding: 5px 7px;
    font-family: monospace;
    text-align: right;
  }

  .message-row {
    display: flex;
    flex-direction: column;
    gap: 4px;
    padding: 12px 20px;
    border-bottom: 1px solid var(--color-separator);
  }

  .line-field {
    display: grid;
    grid-template-columns: 52px minmax(0, 1fr);
    align-items: center;
    gap: 8px;
    margin-top: 6px;
    color: var(--color-foreground-darker, var(--color-foreground));
    font-size: 0.72rem;
  }

  input.text-input {
    box-sizing: border-box;
    width: 100%;
    padding: 7px 9px;
    text-align: left;
  }

  input:focus {
    border-color: color-mix(in oklch, var(--color-foreground) 42%, transparent);
  }

  .preview-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 18px;
    padding: 14px 20px;
  }

  .preview-row p {
    margin: 0;
    color: var(--color-foreground-darker, var(--color-foreground));
    font-size: 0.72rem;
    line-height: 1.45;
  }

  .preview-row button {
    flex-shrink: 0;
    padding: 6px 13px;
    border: 1px solid color-mix(in oklch, var(--color-foreground) 20%, transparent);
    border-radius: 4px;
    background: var(--color-hover);
    color: var(--color-foreground);
    font-size: 0.75rem;
    cursor: pointer;
  }

  .preview-row button:hover:not(:disabled) {
    background: color-mix(in oklch, var(--color-foreground) 17%, transparent);
  }

  .preview-row button:disabled {
    opacity: 0.45;
    cursor: default;
  }
</style>
