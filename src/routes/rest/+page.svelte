<script lang="ts">
  import '../../app.css';
  import Galaxy from './Galaxy.svelte';
  import { onMount } from 'svelte';
  import { getCurrentWebviewWindow } from '@tauri-apps/api/webviewWindow';
  import {
    dismissRestReminder,
    getRestReminderState,
    getSettings,
    onRestReminderState,
  } from '$lib/ipc';
  import { setLocale } from '$lib/locale.svelte.js';
  import type { RestReminderState } from '$lib/types';
  import * as m from '$paraglide/messages.js';

  let reminder = $state<RestReminderState>({
    active: false,
    deadline_ms: 0,
    message: '',
    font_size_px: 64,
    remaining_secs: 0,
    allow_skip: false,
    skip_phrase: '',
    reason: '',
    enabled: true,
    timer_remaining_secs: 0,
    timer_total_secs: 0,
    is_paused: false,
    pause_reason: '',
    next_pause_warning_secs: 0,
  });
  let remaining = $state(0);
  let dismissing = $state(false);
  let confirmation = $state('');
  let confirmationRejected = $state(false);
  let messageElement: HTMLDivElement | undefined = $state();
  let messageLines = $derived(
    reminder.message
      .replace(/\r/g, '')
      .split('\n')
      .map((line) => line.trim())
      .filter(Boolean)
      .slice(0, 2)
  );
  let confirmationMatches = $derived(
    confirmation.trim() !== '' && confirmation.trim() === reminder.skip_phrase.trim()
  );

  function formatTime(totalSeconds: number): string {
    const minutes = Math.floor(totalSeconds / 60);
    const seconds = totalSeconds % 60;
    return `${String(minutes).padStart(2, '0')}:${String(seconds).padStart(2, '0')}`;
  }

  async function dismiss() {
    if (!reminder.allow_skip || !confirmationMatches || dismissing) return;
    dismissing = true;
    confirmationRejected = false;
    try {
      const accepted = await dismissRestReminder(confirmation);
      if (accepted) return;
    } catch {
      // Let the user retry if IPC is temporarily unavailable after system resume.
    }
    if (reminder.active) {
      dismissing = false;
      confirmationRejected = true;
    }
  }

  function fitMessage() {
    if (!messageElement) return;
    const maximum = Math.max(16, reminder.font_size_px || 64);
    messageElement.style.fontSize = `${maximum}px`;
    const available = messageElement.clientWidth;
    const widest = Math.max(
      1,
      ...Array.from(messageElement.querySelectorAll<HTMLElement>('.message-line')).map(
        (line) => line.scrollWidth
      )
    );
    const fitted = Math.max(8, Math.floor(maximum * Math.min(1, available / widest)));
    messageElement.style.fontSize = `${fitted}px`;
  }

  onMount(() => {
    const win = getCurrentWebviewWindow();
    let stopped = false;
    let closing = false;
    const deadline = Number(win.label.split('-').at(-2));
    const tick = () => {
      remaining = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
      if ((!remaining || stopped) && !closing) {
        closing = true;
        void win.close().catch(() => {
          closing = false;
        });
      }
    };
    const update = (state: RestReminderState) => {
      if (!state.active || state.deadline_ms !== deadline) stopped = true;
      else reminder = state;
      tick();
    };
    tick();
    const interval = setInterval(tick, 200);
    const resizeObserver = new ResizeObserver(fitMessage);
    const unlisten = onRestReminderState(update);
    void getRestReminderState()
      .then(update)
      .catch(() => {});
    void getSettings()
      .then((settings) => setLocale(settings.language))
      .catch(() => {});
    if (messageElement) resizeObserver.observe(messageElement);

    return () => {
      clearInterval(interval);
      void unlisten.then((dispose) => dispose()).catch(() => {});
      resizeObserver.disconnect();
    };
  });

  $effect(() => {
    reminder.message;
    reminder.font_size_px;
    requestAnimationFrame(fitMessage);
  });
</script>

<svelte:head>
  <title>{m.rest_overlay_title()}</title>
</svelte:head>

<div class="overlay" role="dialog" aria-modal="true" aria-label={m.rest_overlay_title()}>
  <Galaxy />
  <main>
    <div class="message" bind:this={messageElement} aria-live="polite">
      {#each messageLines.length ? messageLines : [m.rest_default_message()] as line}
        <span class="message-line">{line}</span>
      {/each}
    </div>
    <div class="countdown" aria-live="polite">{formatTime(remaining)}</div>
    {#if reminder.allow_skip}
      <form
        class="skip-form"
        onsubmit={(event) => {
          event.preventDefault();
          void dismiss();
        }}
      >
        <label for="skip-confirmation">
          {m.rest_overlay_skip_prompt({ phrase: reminder.skip_phrase })}
        </label>
        <div class="skip-row">
          <input
            id="skip-confirmation"
            type="text"
            autocomplete="off"
            spellcheck="false"
            bind:value={confirmation}
            oninput={() => (confirmationRejected = false)}
          />
          <button type="submit" disabled={dismissing || !confirmationMatches}>
            {m.rest_overlay_skip()}
          </button>
        </div>
        {#if confirmationRejected}
          <span class="error" role="alert">{m.rest_overlay_skip_mismatch()}</span>
        {/if}
      </form>
    {/if}
  </main>
</div>

<style>
  :global(html),
  :global(body) {
    width: 100%;
    height: 100%;
    margin: 0;
    overflow: hidden;
    background: #000;
    color: #fff;
  }

  .overlay {
    position: fixed;
    inset: 0;
    display: grid;
    place-items: center;
    background: #000;
    user-select: none;
  }

  main {
    position: relative;
    isolation: isolate;
    width: min(900px, calc(100vw - 64px));
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 28px;
    text-align: center;
  }

  main::before {
    content: '';
    position: absolute;
    inset: -16px;
    background: rgba(0, 0, 0, 0.92);
    box-shadow: 0 0 80px 64px rgba(0, 0, 0, 0.92);
    pointer-events: none;
    z-index: -1;
  }

  .message {
    margin: 0;
    width: 100%;
    max-width: 100%;
    font-weight: 500;
    line-height: 1.2;
    letter-spacing: -0.02em;
  }

  .message-line {
    display: block;
    overflow: hidden;
    text-overflow: clip;
    white-space: nowrap;
  }

  .countdown {
    font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
    font-size: clamp(3rem, 8vw, 8rem);
    font-variant-numeric: tabular-nums;
    color: rgba(255, 255, 255, 0.72);
  }

  .skip-form {
    display: flex;
    width: min(560px, 100%);
    flex-direction: column;
    gap: 10px;
    align-items: center;
  }

  .skip-form label {
    color: rgba(255, 255, 255, 0.58);
    font-size: 0.86rem;
  }

  .skip-row {
    display: flex;
    width: 100%;
    gap: 10px;
  }

  input,
  button {
    box-sizing: border-box;
    border: 1px solid rgba(255, 255, 255, 0.28);
    background: rgba(255, 255, 255, 0.08);
    color: #fff;
    font: inherit;
  }

  input {
    min-width: 0;
    flex: 1;
    padding: 12px 16px;
    border-radius: 8px;
    outline: none;
  }

  input:focus {
    border-color: rgba(255, 255, 255, 0.58);
  }

  button {
    min-width: 140px;
    padding: 12px 24px;
    border-radius: 999px;
    cursor: pointer;
    transition:
      background 0.15s ease,
      border-color 0.15s ease;
  }

  button:hover:not(:disabled) {
    background: rgba(255, 255, 255, 0.16);
    border-color: rgba(255, 255, 255, 0.48);
  }

  button:disabled {
    opacity: 0.45;
    cursor: default;
  }

  .error {
    color: #ff9a9a;
    font-size: 0.78rem;
  }

  @media (max-width: 520px) {
    main {
      width: min(900px, calc(100vw - 32px));
      gap: 20px;
    }

    .skip-row {
      flex-direction: column;
    }
  }
</style>
