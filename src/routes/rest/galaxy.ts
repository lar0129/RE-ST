export function paintGalaxy(canvas: HTMLCanvasElement, width: number, height: number) {
  const context = canvas.getContext('2d');
  if (!context || !width || !height) return;
  const scale = Math.min(1.5, 2400 / Math.max(width, height));
  canvas.width = Math.round(width * scale);
  canvas.height = Math.round(height * scale);
  context.scale(scale, scale);
  context.globalCompositeOperation = 'lighter';

  let seed = 7327;
  function random() {
    seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
    return seed / 4294967296;
  }

  const glow = (left: number, top: number, radius: number, color: string, strength: number) => {
    const gradient = context.createRadialGradient(left, top, 0, left, top, radius);
    gradient.addColorStop(0, `rgba(${color},${strength})`);
    gradient.addColorStop(0.4, `rgba(${color},${strength * 0.35})`);
    gradient.addColorStop(1, `rgba(${color},0)`);
    context.fillStyle = gradient;
    context.fillRect(left - radius, top - radius, radius * 2, radius * 2);
  };

  const span = Math.min(width, height);
  const density = Math.min(2, (width * height) / 1800000);
  const colors = ['72,119,242', '126,91,236', '55,171,235'];
  for (const side of [-1, 1]) {
    const phase = side === 1 ? 0.18 : 0.68;
    const curve = (fraction: number) =>
      height * (0.5 + side * (0.34 - 0.105 * Math.cos((fraction - phase) * 5.4)));
    for (let cloud = 0; cloud < 90; cloud++) {
      const fraction = random();
      const center = curve(fraction) + span * (random() - 0.5) * 0.1;
      const tint = colors[Math.floor(random() * colors.length)];
      glow(
        fraction * width,
        center,
        span * (0.035 + random() * 0.15),
        tint,
        0.019 + random() * 0.058
      );
    }

    for (let grain = 0; grain < 19000 * density; grain++) {
      const fraction = random();
      const wave = Math.sin(fraction * 18 + side) * 0.027;
      const depth = (random() + random() + random() - 1.5) * (0.02 + random() * 0.14);
      const center = curve(fraction) + span * (depth + (grain % 3 ? wave : -wave));
      context.fillStyle = grain % 3 ? '#9cafff' : '#ccafff';
      context.globalAlpha = 0.045 + random() ** 3 * 0.39;
      const size = 0.55 + random() * 0.95;
      context.fillRect(fraction * width, center, size, size);
    }
    context.globalAlpha = 1;
  }

  for (let star = 0; star < 2200 * density; star++) {
    const left = random() * width;
    const top = random() * height;
    const light = random() ** 5;
    const size = 0.75 + 1.5 * light;
    if (light > 0.94) {
      glow(left, top, 13, '75,162,255', 0.32);
      glow(left, top, 3, '180,216,255', 0.68);
      context.fillStyle = '#abcfff42';
      context.fillRect(left - 5, top, 10, 0.7);
      context.fillRect(left, top - 5, 0.7, 10);
    }
    context.fillStyle = `rgba(203,220,255,${0.16 + 0.78 * light})`;
    context.fillRect(left - size / 2, top - size / 2, size, size);
  }
}
