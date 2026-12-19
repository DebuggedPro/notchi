"use client";

let audioContext: AudioContext | null = null;
let soundEnabled = true;
let initialized = false;
let lastHoverTime = 0;
const HOVER_THROTTLE_MS = 80;

const STORAGE_KEY = "notchi-sound-enabled";

export function initAudio(): AudioContext | null {
  if (typeof window === "undefined") return null;

  if (!audioContext) {
    const AudioContextClass =
      window.AudioContext ||
      (window as unknown as { webkitAudioContext: typeof AudioContext })
        .webkitAudioContext;
    if (!AudioContextClass) return null;
    audioContext = new AudioContextClass();
  }

  if (audioContext.state === "suspended") {
    audioContext.resume();
  }

  if (!initialized && typeof window !== "undefined") {
    const stored = localStorage.getItem(STORAGE_KEY);
    if (stored !== null) {
      soundEnabled = stored === "true";
    }
    initialized = true;
  }

  return audioContext;
}

export function isSoundEnabled(): boolean {
  if (!initialized && typeof window !== "undefined") {
    const stored = localStorage.getItem(STORAGE_KEY);
    if (stored !== null) {
      soundEnabled = stored === "true";
    }
    initialized = true;
  }
  return soundEnabled;
}

export function setSoundEnabled(enabled: boolean): void {
  soundEnabled = enabled;
  if (typeof window !== "undefined") {
    localStorage.setItem(STORAGE_KEY, String(enabled));
  }
}

export function toggleSound(): boolean {
  setSoundEnabled(!soundEnabled);
  return soundEnabled;
}

function playTone(
  frequency: number,
  duration: number,
  type: OscillatorType = "sine",
  volume: number = 0.1,
  frequencyEnd?: number
): void {
  if (!soundEnabled) return;

  const ctx = initAudio();
  if (!ctx) return;

  const now = ctx.currentTime;
  const osc = ctx.createOscillator();
  const gain = ctx.createGain();

  osc.type = type;
  osc.frequency.setValueAtTime(frequency, now);

  if (frequencyEnd) {
    osc.frequency.exponentialRampToValueAtTime(frequencyEnd, now + duration * 0.8);
  }

  gain.gain.setValueAtTime(0, now);
  gain.gain.linearRampToValueAtTime(volume, now + 0.01);
  gain.gain.linearRampToValueAtTime(volume * 0.8, now + duration * 0.5);
  gain.gain.linearRampToValueAtTime(0, now + duration);

  osc.connect(gain);
  gain.connect(ctx.destination);

  osc.start(now);
  osc.stop(now + duration);
}

function playChord(
  frequencies: number[],
  duration: number,
  type: OscillatorType = "sine",
  volume: number = 0.05
): void {
  frequencies.forEach((freq) => {
    playTone(freq, duration, type, volume);
  });
}

export function playHoverTick(): void {
  const now = Date.now();
  if (now - lastHoverTime < HOVER_THROTTLE_MS) return;
  lastHoverTime = now;

  playTone(1200, 0.04, "sine", 0.03);
}

export function playClickPop(): void {
  playTone(800, 0.06, "sine", 0.08);
  setTimeout(() => {
    playTone(1000, 0.04, "sine", 0.05);
  }, 20);
}

export function playNotchExpand(): void {
  playTone(400, 0.15, "sine", 0.06, 800);
  setTimeout(() => {
    playTone(600, 0.1, "sine", 0.04, 900);
  }, 50);
}

export function playNotchCollapse(): void {
  playTone(800, 0.12, "sine", 0.05, 400);
}

export function playMascotChirp(): void {
  playTone(880, 0.08, "sine", 0.08);
  setTimeout(() => {
    playTone(1100, 0.1, "sine", 0.07);
  }, 80);
}

export function playSuccessChime(): void {
  playChord([523.25, 659.25, 783.99], 0.15, "sine", 0.04);
  setTimeout(() => {
    playChord([587.33, 739.99, 880], 0.2, "sine", 0.05);
  }, 120);
  setTimeout(() => {
    playChord([659.25, 830.61, 987.77], 0.3, "sine", 0.04);
  }, 250);
}

export function playAccordionToggle(expanding: boolean): void {
  if (expanding) {
    playTone(600, 0.08, "sine", 0.05, 800);
  } else {
    playTone(800, 0.08, "sine", 0.04, 600);
  }
}

export function playThemeSwitch(): void {
  playTone(700, 0.06, "sine", 0.06);
  setTimeout(() => {
    playTone(900, 0.08, "sine", 0.05);
  }, 40);
}

export function playWaveSound(): void {
  playTone(523.25, 0.1, "sine", 0.06);
  setTimeout(() => {
    playTone(659.25, 0.12, "sine", 0.05);
  }, 80);
}

export function playJumpSound(): void {
  playTone(300, 0.08, "sine", 0.07, 600);
  setTimeout(() => {
    playTone(500, 0.06, "sine", 0.05, 400);
  }, 100);
}

export function playSpinSound(): void {
  playTone(400, 0.15, "sine", 0.05, 800);
  setTimeout(() => {
    playTone(600, 0.1, "sine", 0.04, 900);
  }, 60);
  setTimeout(() => {
    playTone(800, 0.08, "sine", 0.03, 1000);
  }, 120);
}

export function playNodSound(): void {
  playTone(700, 0.05, "sine", 0.04);
  setTimeout(() => {
    playTone(750, 0.05, "sine", 0.04);
  }, 120);
}

export function playCelebrateSound(): void {
  const notes = [523.25, 659.25, 783.99, 880, 1046.5];
  notes.forEach((freq, i) => {
    setTimeout(() => {
      playTone(freq, 0.12, "sine", 0.05);
    }, i * 60);
  });
  setTimeout(() => {
    playChord([1046.5, 1318.51, 1567.98], 0.25, "sine", 0.03);
  }, 350);
}

export const sounds = {
  hover: playHoverTick,
  click: playClickPop,
  notchExpand: playNotchExpand,
  notchCollapse: playNotchCollapse,
  mascot: playMascotChirp,
  success: playSuccessChime,
  accordion: playAccordionToggle,
  theme: playThemeSwitch,
  wave: playWaveSound,
  jump: playJumpSound,
  spin: playSpinSound,
  nod: playNodSound,
  celebrate: playCelebrateSound,
};
