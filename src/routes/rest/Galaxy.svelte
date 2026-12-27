<script lang="ts">
  import { onMount } from 'svelte';
  import { paintGalaxy } from './galaxy';

  let canvas: HTMLCanvasElement;

  onMount(() => {
    let frame: number;
    const observer = new ResizeObserver(() => {
      cancelAnimationFrame(frame);
      frame = requestAnimationFrame(() =>
        paintGalaxy(canvas, canvas.clientWidth, canvas.clientHeight)
      );
    });
    observer.observe(canvas);
    return () => {
      cancelAnimationFrame(frame);
      observer.disconnect();
    };
  });
</script>

<div class="sky" aria-hidden="true">
  <canvas bind:this={canvas}></canvas>
</div>

<style>
  .sky {
    position: absolute;
    inset: 0;
    pointer-events: none;
    overflow: hidden;
    background: #000;
  }

  canvas {
    position: absolute;
    inset: -10%;
    width: 120%;
    height: 120%;
    opacity: 0.86;
  }

  .sky::after {
    content: '';
    position: absolute;
    inset: 0;
    background: radial-gradient(ellipse at center, black 12%, #000c 33%, transparent 71%);
  }

  @media (prefers-reduced-motion: no-preference) {
    canvas {
      animation: drift 48s ease-in-out infinite alternate;
    }

    .sky::before {
      content: '';
      position: absolute;
      inset: -15%;
      background:
        radial-gradient(ellipse at 22% 78%, #38358b50, transparent 32%),
        radial-gradient(ellipse at 80% 22%, #245a913d, transparent 30%);
      animation: drift 21s ease-in-out infinite alternate-reverse;
    }
  }

  @keyframes drift {
    from {
      transform: translate(-4%, 2%) rotate(-2deg) scale(1.06);
    }
    to {
      transform: translate(4%, -2%) rotate(2deg) scale(1.12);
    }
  }
</style>
