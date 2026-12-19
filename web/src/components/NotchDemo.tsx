"use client";

import {
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
  type CSSProperties,
  type MouseEvent as ReactMouseEvent,
  type PointerEvent as ReactPointerEvent,
} from "react";
import { motion, AnimatePresence } from "framer-motion";
import { AppleIcon } from "@/components/AppleIcon";
import { triggerMascotEvent } from "@/lib/mascotContext";
import {
  playNotchExpand,
  playNotchCollapse,
  playThemeSwitch,
  playClickPop,
} from "@/lib/sound";

type Theme = "dark" | "liquid-glass" | "light";
type FeatureTab = "today" | "cpu" | "ai" | "media" | "portal";
type CpuScope = "live" | "24h" | "7d";
type EnergyTier = "Low" | "Med" | "High";
type RowAction =
  | { kind: "idle" }
  | { kind: "switching" }
  | { kind: "requesting" }
  | { kind: "closing"; progress: number }
  | { kind: "closed" };

const notchSpring = { type: "spring" as const, stiffness: 420, damping: 34 };
const EAR_PATH_LEFT = "M0 0C11.046 0 20 8.954 20 20V0H0Z";
const EAR_PATH_RIGHT = "M20 0C8.954 0 0 8.954 0 20V0H20Z";

const CAT = {
  ai: "#B88CFF",
  dev: "#51E08C",
  browsers: "#59EBF2",
  media: "#FA6B9E",
  other: "#C7B88C",
} as const;

const TRACKS = [
  {
    title: "Midnight City",
    artist: "M83 · Hurry Up, We're Dreaming",
    art: "from-[#1B3A6B] via-[#C45C8A] to-[#F0A36B]",
    duration: 243,
  },
  {
    title: "Electric Feel",
    artist: "MGMT · Oracular Spectacular",
    art: "from-[#0F766E] via-[#6366F1] to-[#EC4899]",
    duration: 230,
  },
  {
    title: "Nightcall",
    artist: "Kavinsky · OutRun",
    art: "from-[#1E1B4B] via-[#7C3AED] to-[#F43F5E]",
    duration: 258,
  },
] as const;

const DOCK_APPS = [
  { name: "Finder", gradient: "from-[#5AC8FA] to-[#007AFF]", glyph: "ƒ" },
  { name: "Safari", gradient: "from-[#34C759] to-[#007AFF]", glyph: "🧭" },
  { name: "Spotify", gradient: "from-[#1DB954] to-[#191414]", glyph: "♪" },
  { name: "Cursor", gradient: "from-[#1D1D1F] to-[#3F3F46]", glyph: "▣" },
  { name: "Messages", gradient: "from-[#34C759] to-[#30D158]", glyph: "💬" },
  { name: "Photos", gradient: "from-[#FFCC00] via-[#FF2D55] to-[#AF52DE]", glyph: "◇" },
] as const;

type DemoApp = {
  id: string;
  name: string;
  short: string;
  glyph: string;
  gradient: string;
  category: keyof typeof CAT;
  ring: string;
  runtime24h: string;
  runtime7d: string;
  dailyAvg: string;
  ram: string;
  energy: EnergyTier;
  share: number;
  cpu: number;
};

const DEMO_APPS: DemoApp[] = [
  {
    id: "cursor",
    name: "Cursor",
    short: "Cursor",
    glyph: "▣",
    gradient: "from-[#1D1D1F] to-[#52525B]",
    category: "dev",
    ring: CAT.dev,
    runtime24h: "4h 12m",
    runtime7d: "26h 40m",
    dailyAvg: "3.8h/d",
    ram: "620 MB",
    energy: "Low",
    share: 0.92,
    cpu: 18,
  },
  {
    id: "chrome",
    name: "Google Chrome",
    short: "Chrome",
    glyph: "◉",
    gradient: "from-[#4285F4] via-[#34A853] to-[#FBBC05]",
    category: "browsers",
    ring: CAT.browsers,
    runtime24h: "3h 48m",
    runtime7d: "21h 15m",
    dailyAvg: "3.0h/d",
    ram: "1.2 GB",
    energy: "Med",
    share: 0.78,
    cpu: 12,
  },
  {
    id: "grok",
    name: "Grok",
    short: "Grok",
    glyph: "✦",
    gradient: "from-[#111111] to-[#333333]",
    category: "ai",
    ring: CAT.ai,
    runtime24h: "2h 15m",
    runtime7d: "14h 10m",
    dailyAvg: "2.0h/d",
    ram: "337 MB",
    energy: "Low",
    share: 0.55,
    cpu: 6,
  },
  {
    id: "chatgpt",
    name: "ChatGPT",
    short: "ChatGPT",
    glyph: "◎",
    gradient: "from-[#10A37F] to-[#0D8A6A]",
    category: "ai",
    ring: CAT.ai,
    runtime24h: "1h 42m",
    runtime7d: "11h 05m",
    dailyAvg: "1.6h/d",
    ram: "412 MB",
    energy: "Low",
    share: 0.42,
    cpu: 4,
  },
  {
    id: "claude",
    name: "Claude",
    short: "Claude",
    glyph: "✶",
    gradient: "from-[#D97757] to-[#C45C3A]",
    category: "ai",
    ring: CAT.ai,
    runtime24h: "1h 08m",
    runtime7d: "8h 22m",
    dailyAvg: "1.2h/d",
    ram: "288 MB",
    energy: "Low",
    share: 0.34,
    cpu: 3,
  },
];

const HALO_APPS = [
  ...DEMO_APPS,
  {
    id: "ollama",
    name: "Ollama",
    short: "Ollama",
    glyph: "🦙",
    gradient: "from-[#1E293B] to-[#334155]",
    category: "ai" as const,
    ring: CAT.ai,
    runtime24h: "52m",
    runtime7d: "6h 10m",
    dailyAvg: "0.9h/d",
    ram: "180 MB",
    energy: "Low" as EnergyTier,
    share: 0.22,
    cpu: 2,
  },
];

type GridCat = keyof typeof CAT;

type GridApp = {
  id: string;
  name: string;
  short: string;
  glyph: string;
  gradient: string;
  category: GridCat;
  mem: string;
  memMB: number;
  uptime: string;
  energy: EnergyTier;
  share: number;
  multi?: "browser" | "windows";
};

const GRID_APPS: GridApp[] = [
  { id: "chrome", name: "Google Chrome", short: "Chrome", glyph: "◉", gradient: "from-[#4285F4] via-[#34A853] to-[#FBBC05]", category: "browsers", mem: "1.2G", memMB: 1229, uptime: "3h 48m", energy: "Med", share: 1, multi: "browser" },
  { id: "cursor", name: "Cursor", short: "Cursor", glyph: "▣", gradient: "from-[#1D1D1F] to-[#52525B]", category: "dev", mem: "620M", memMB: 620, uptime: "4h 12m", energy: "Low", share: 0.62, multi: "windows" },
  { id: "chatgpt", name: "ChatGPT", short: "ChatGPT", glyph: "◎", gradient: "from-[#10A37F] to-[#0D8A6A]", category: "ai", mem: "412M", memMB: 412, uptime: "1h 42m", energy: "Low", share: 0.4 },
  { id: "grok", name: "Grok", short: "Grok", glyph: "✦", gradient: "from-[#111111] to-[#333333]", category: "ai", mem: "337M", memMB: 337, uptime: "2h 15m", energy: "Low", share: 0.34 },
  { id: "claude", name: "Claude", short: "Claude", glyph: "✶", gradient: "from-[#D97757] to-[#C45C3A]", category: "ai", mem: "288M", memMB: 288, uptime: "1h 08m", energy: "Low", share: 0.3 },
  { id: "vscode", name: "Visual Studio Code", short: "VS Code", glyph: "❮❯", gradient: "from-[#2BA7E0] to-[#1B6FA8]", category: "dev", mem: "410M", memMB: 410, uptime: "2h 36m", energy: "Low", share: 0.38, multi: "windows" },
  { id: "slack", name: "Slack", short: "Slack", glyph: "#", gradient: "from-[#611F69] to-[#36C5F0]", category: "media", mem: "248M", memMB: 248, uptime: "3h 10m", energy: "Low", share: 0.24 },
  { id: "codex", name: "Codex", short: "Codex", glyph: "⌘", gradient: "from-[#1D1D1F] to-[#3F3F46]", category: "ai", mem: "210M", memMB: 210, uptime: "58m", energy: "Low", share: 0.22 },
  { id: "safari", name: "Safari", short: "Safari", glyph: "🧭", gradient: "from-[#34C759] to-[#0A84FF]", category: "browsers", mem: "207M", memMB: 207, uptime: "1h 20m", energy: "Low", share: 0.2 },
  { id: "ollama", name: "Ollama", short: "Ollama", glyph: "🦙", gradient: "from-[#1E293B] to-[#334155]", category: "ai", mem: "180M", memMB: 180, uptime: "52m", energy: "Low", share: 0.18 },
  { id: "spotify", name: "Spotify", short: "Spotify", glyph: "♪", gradient: "from-[#1DB954] to-[#191414]", category: "media", mem: "176M", memMB: 176, uptime: "2h 04m", energy: "Low", share: 0.17 },
  { id: "figma", name: "Figma", short: "Figma", glyph: "◆", gradient: "from-[#F24E1E] via-[#A259FF] to-[#0ACF83]", category: "other", mem: "164M", memMB: 164, uptime: "46m", energy: "Low", share: 0.16 },
  { id: "notion", name: "Notion", short: "Notion", glyph: "N", gradient: "from-[#FFFFFF] to-[#D4D4D8]", category: "other", mem: "152M", memMB: 152, uptime: "38m", energy: "Low", share: 0.15 },
  { id: "terminal", name: "Terminal", short: "Terminal", glyph: ">_", gradient: "from-[#2C2C2E] to-[#000000]", category: "dev", mem: "96M", memMB: 96, uptime: "4h 40m", energy: "Low", share: 0.12 },
  { id: "discord", name: "Discord", short: "Discord", glyph: "🎮", gradient: "from-[#5865F2] to-[#404EED]", category: "media", mem: "142M", memMB: 142, uptime: "1h 12m", energy: "Low", share: 0.14 },
  { id: "finder", name: "Finder", short: "Finder", glyph: "☺", gradient: "from-[#5AC8FA] to-[#007AFF]", category: "other", mem: "88M", memMB: 88, uptime: "5h 02m", energy: "Low", share: 0.1 },
  { id: "mail", name: "Mail", short: "Mail", glyph: "✉", gradient: "from-[#5AC8FA] to-[#0A84FF]", category: "media", mem: "74M", memMB: 74, uptime: "1h 30m", energy: "Low", share: 0.09 },
  { id: "notes", name: "Notes", short: "Notes", glyph: "▤", gradient: "from-[#FFD60A] to-[#FF9F0A]", category: "other", mem: "61M", memMB: 61, uptime: "22m", energy: "Low", share: 0.08 },
  { id: "preview", name: "Preview", short: "Preview", glyph: "▣", gradient: "from-[#0A84FF] to-[#5E5CE6]", category: "other", mem: "54M", memMB: 54, uptime: "14m", energy: "Low", share: 0.07 },
  { id: "xcode", name: "Xcode", short: "Xcode", glyph: "🔨", gradient: "from-[#1E9BF0] to-[#0B5FB0]", category: "dev", mem: "310M", memMB: 310, uptime: "1h 05m", energy: "Med", share: 0.28 },
];

const GRID_GROUPS: { id: GridCat; label: string }[] = [
  { id: "ai", label: "AI" },
  { id: "dev", label: "Dev" },
  { id: "browsers", label: "Web" },
  { id: "media", label: "Media" },
  { id: "other", label: "Other" },
];

type WindowEntry = { id: string; title: string; tabs?: number; profile?: boolean };

const APP_WINDOWS: Record<string, WindowEntry[]> = {
  chrome: [
    { id: "chrome-work", title: "Work", tabs: 14, profile: true },
    { id: "chrome-personal", title: "Personal", tabs: 6, profile: true },
    { id: "chrome-demo", title: "Client Demo", tabs: 4, profile: true },
  ],
  cursor: [
    { id: "cursor-dash", title: "NotchDashboard.swift — notchi" },
    { id: "cursor-web", title: "page.tsx — notchi/web" },
  ],
  vscode: [
    { id: "vscode-api", title: "server.ts — api" },
    { id: "vscode-readme", title: "README.md — docs" },
  ],
  safari: [
    { id: "safari-main", title: "Safari — 9 tabs", tabs: 9 },
  ],
};

const CONVERSATIONS = [
  { id: "conv-claude", app: "Claude Code", glyph: "✶", gradient: "from-[#D97757] to-[#C45C3A]", title: "Refactor notch dashboard grid", summary: "Claude Code · Local session", state: "Working" },
  { id: "conv-codex", app: "Codex", glyph: "⌘", gradient: "from-[#1D1D1F] to-[#3F3F46]", title: "Add Chrome profile close tests", summary: "Codex · Local session", state: "Thinking" },
  { id: "conv-cursor", app: "Cursor", glyph: "▣", gradient: "from-[#1D1D1F] to-[#52525B]", title: "notchi — NotchDashboard.swift", summary: "Cursor · Workspace", state: "Active" },
  { id: "conv-ollama", app: "Ollama", glyph: "🦙", gradient: "from-[#1E293B] to-[#334155]", title: "llama3.1:8b", summary: "Loaded in memory · 4.7 GB", state: "Loaded" },
  { id: "conv-chatgpt", app: "ChatGPT", glyph: "◎", gradient: "from-[#10A37F] to-[#0D8A6A]", title: "Landing page copy ideas", summary: "Chrome · Active AI tab", state: "Active" },
  { id: "conv-grok", app: "Grok", glyph: "✦", gradient: "from-[#111111] to-[#333333]", title: "Compact menu layout review", summary: "Chrome · grok.com", state: "Active" },
];

const AI_APPS = [
  { id: "grok", name: "Grok", glyph: "✦", gradient: "from-[#111] to-[#333]", ram: "337 MB", runtime: "2h 15m", energy: "Low" as EnergyTier, share: 0.28 },
  { id: "chatgpt", name: "ChatGPT", glyph: "◎", gradient: "from-[#10A37F] to-[#0D8A6A]", ram: "412 MB", runtime: "1h 42m", energy: "Low" as EnergyTier, share: 0.22 },
  { id: "codex", name: "Codex", glyph: "⌘", gradient: "from-[#1D1D1F] to-[#3F3F46]", ram: "210 MB", runtime: "58m", energy: "Low" as EnergyTier, share: 0.14 },
  { id: "ollama", name: "Ollama", glyph: "🦙", gradient: "from-[#1E293B] to-[#334155]", ram: "180 MB", runtime: "52m", energy: "Low" as EnergyTier, share: 0.12 },
  { id: "cursor", name: "Cursor", glyph: "▣", gradient: "from-[#1D1D1F] to-[#52525B]", ram: "620 MB", runtime: "4h 12m", energy: "Med" as EnergyTier, share: 0.18 },
  { id: "claude", name: "Claude", glyph: "✶", gradient: "from-[#D97757] to-[#C45C3A]", ram: "288 MB", runtime: "1h 08m", energy: "Low" as EnergyTier, share: 0.16 },
];

const GROUPS = [
  { id: "ai", label: "AI", count: 6, mem: "1.4 GB", color: CAT.ai, share: 0.38 },
  { id: "dev", label: "Dev", count: 2, mem: "2.1 GB", color: CAT.dev, share: 0.32 },
  { id: "browsers", label: "Browsers", count: 1, mem: "1.2 GB", color: CAT.browsers, share: 0.22 },
  { id: "media", label: "Media", count: 1, mem: "180 MB", color: CAT.media, share: 0.08 },
];

const HOURLY_24H = [
  0.12, 0.08, 0.05, 0.04, 0.06, 0.18, 0.42, 0.68, 0.85, 0.92, 0.78, 0.7,
  0.65, 0.72, 0.88, 0.95, 0.9, 0.82, 0.74, 0.58, 0.45, 0.32, 0.22, 0.15,
];

const WEEKLY_7D = [
  { day: "Mon", ai: 3.2, dev: 4.1, browsers: 2.4, media: 0.6 },
  { day: "Tue", ai: 2.8, dev: 3.6, browsers: 2.1, media: 0.8 },
  { day: "Wed", ai: 3.5, dev: 4.8, browsers: 2.8, media: 0.5 },
  { day: "Thu", ai: 2.4, dev: 3.2, browsers: 3.1, media: 1.1 },
  { day: "Fri", ai: 3.1, dev: 4.4, browsers: 2.6, media: 0.9 },
  { day: "Sat", ai: 1.6, dev: 1.2, browsers: 1.8, media: 1.4 },
  { day: "Sun", ai: 1.2, dev: 0.9, browsers: 1.5, media: 1.2 },
];

function formatClock(date: Date) {
  return date.toLocaleString("en-US", {
    weekday: "short",
    hour: "numeric",
    minute: "2-digit",
    hour12: true,
  });
}

function formatMmSs(totalSeconds: number) {
  const safe = Math.max(0, Math.floor(totalSeconds));
  const m = Math.floor(safe / 60);
  const s = safe % 60;
  return `${m}:${s.toString().padStart(2, "0")}`;
}

function energyClass(tier: EnergyTier) {
  if (tier === "High") return "text-[#F26161] bg-[#F26161]/20";
  if (tier === "Med") return "text-[#FF9E47] bg-[#FF9E47]/20";
  return "text-[#51E08C] bg-[#51E08C]/20";
}

function NotchEar({ side, fill }: { side: "left" | "right"; fill: string }) {
  const isLeft = side === "left";
  return (
    <svg
      className={`pointer-events-none absolute top-0 z-10 h-[14px] w-[14px] sm:h-4 sm:w-4 ${
        isLeft ? "-left-[13.5px] sm:-left-[15.5px]" : "-right-[13.5px] sm:-right-[15.5px]"
      }`}
      viewBox="0 0 20 20"
      aria-hidden="true"
    >
      <path d={isLeft ? EAR_PATH_LEFT : EAR_PATH_RIGHT} fill={fill} />
    </svg>
  );
}

function Waveform({
  playing,
  colorClass,
  compact = false,
}: {
  playing: boolean;
  colorClass: string;
  compact?: boolean;
}) {
  const bars = compact ? 4 : 5;
  return (
    <div className={`flex items-end gap-[2px] ${compact ? "h-3" : "h-4"}`}>
      {Array.from({ length: bars }).map((_, i) => (
        <motion.span
          key={i}
          className={`w-[2px] rounded-full ${colorClass}`}
          animate={
            playing
              ? {
                  height: [
                    compact ? 4 : 5,
                    compact ? 12 : 16,
                    compact ? 6 : 8,
                    compact ? 10 : 14,
                    compact ? 4 : 5,
                  ],
                }
              : { height: compact ? 4 : 5 }
          }
          transition={
            playing
              ? {
                  duration: 0.7 + i * 0.08,
                  repeat: Infinity,
                  ease: "easeInOut",
                  delay: i * 0.07,
                }
              : { duration: 0.2 }
          }
          style={{ height: compact ? 4 : 5 }}
        />
      ))}
    </div>
  );
}

function StatusIcons({ light }: { light: boolean }) {
  const stroke = light ? "#1D1D1F" : "#F5F5F7";
  return (
    <div className="flex items-center gap-1.5 sm:gap-2">
      <svg className="h-3 w-3 sm:h-3.5 sm:w-3.5" viewBox="0 0 24 24" fill="none" aria-hidden>
        <path
          d="M5 12.5c2.8-3.2 6.4-4.8 10.2-4.8 1.4 0 2.7.2 4 .7"
          stroke={stroke}
          strokeWidth="1.6"
          strokeLinecap="round"
        />
        <path
          d="M8.2 15.2c1.9-2 4.2-3 6.8-3 1 0 1.9.2 2.8.5"
          stroke={stroke}
          strokeWidth="1.6"
          strokeLinecap="round"
          opacity="0.75"
        />
        <circle cx="12.5" cy="18.2" r="1.3" fill={stroke} />
      </svg>
      <div className="flex items-center gap-1">
        <svg className="h-3.5 w-[18px]" viewBox="0 0 28 14" fill="none" aria-hidden>
          <rect
            x="1"
            y="2.5"
            width="22"
            height="9"
            rx="2.2"
            stroke={stroke}
            strokeWidth="1.4"
            opacity="0.9"
          />
          <rect x="3" y="4.3" width="15.5" height="5.4" rx="1.2" fill={stroke} />
          <path d="M24.5 5.2v3.6c1.1-.5 1.1-3.1 0-3.6Z" fill={stroke} opacity="0.7" />
        </svg>
        <span className="text-[10px] font-medium tabular-nums sm:text-[11px]">78%</span>
      </div>
    </div>
  );
}

function AppGlyph({
  glyph,
  gradient,
  size = 28,
}: {
  glyph: string;
  gradient: string;
  size?: number;
}) {
  return (
    <span
      className={`inline-flex shrink-0 items-center justify-center rounded-[22%] bg-gradient-to-br text-white shadow-sm ${gradient}`}
      style={{ width: size, height: size, fontSize: size * 0.42 }}
    >
      {glyph}
    </span>
  );
}

function EnergyPill({ tier, label }: { tier: EnergyTier; label?: string }) {
  return (
    <span
      className={`rounded-full px-1.5 py-0.5 text-[9px] font-bold tabular-nums ${energyClass(tier)}`}
    >
      {label ?? tier}
    </span>
  );
}

function FrostCard({
  children,
  className = "",
}: {
  children: React.ReactNode;
  className?: string;
}) {
  return (
    <div
      className={`notch-clear-card rounded-[12px] border border-white/[0.18] bg-white/[0.07] ${className}`}
    >
      {children}
    </div>
  );
}

function SectionLabel({ text }: { text: string }) {
  return (
    <p className="text-[10px] font-semibold uppercase tracking-[0.4px] text-white/45">
      {text}
    </p>
  );
}

function ActionPill({
  title,
  tone,
  onClick,
}: {
  title: string;
  tone: "focus" | "danger";
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      onClick={(e) => {
        e.stopPropagation();
        playClickPop();
        onClick();
      }}
      className={`notch-action-pill notch-action-pill--${tone}`}
    >
      {title}
    </button>
  );
}

function RowStatusPill({
  label,
  tone,
}: {
  label: string;
  tone: "focus" | "danger" | "success";
}) {
  return (
    <span className={`notch-row-status notch-row-status--${tone}`}>
      {tone !== "success" && <span className="notch-row-spinner" aria-hidden />}
      {tone === "success" && <span aria-hidden>✓</span>}
      {label}
    </span>
  );
}

function OrbitalPulse({ active }: { active: boolean }) {
  return (
    <div className="notch-orbital relative h-12 w-12 shrink-0">
      {[0, 1, 2].map((ring) => (
        <span
          key={ring}
          className="notch-orbital-ring"
          style={
            {
              "--ring": ring,
              opacity: active ? 0.55 + ring * 0.12 : 0.28,
            } as CSSProperties
          }
        />
      ))}
      <span className={`notch-orbital-core ${active ? "is-active" : ""}`} />
      <span className="notch-orbital-dot" />
    </div>
  );
}

function ShareBar({
  segments,
}: {
  segments: { id: string; color: string; share: number; label?: string }[];
}) {
  const total = Math.max(
    segments.reduce((sum, s) => sum + s.share, 0),
    0.01
  );
  return (
    <div className="flex h-2.5 w-full gap-0.5 overflow-hidden rounded-full">
      {segments.map((seg) => (
        <div
          key={seg.id}
          title={seg.label}
          className="h-full min-w-[6px] rounded-full"
          style={{
            background: seg.color,
            width: `${(seg.share / total) * 100}%`,
          }}
        />
      ))}
    </div>
  );
}

function ConsumptionRing({
  app,
  state,
  selected,
}: {
  app: GridApp;
  state: RowAction;
  selected: boolean;
}) {
  const size = 46;
  const stroke = 3.5;
  const r = (size - stroke) / 2;
  const c = 2 * Math.PI * r;
  const share = Math.max(0.1, Math.min(1, app.share));
  const color = CAT[app.category];
  const busy = state.kind === "closing" || state.kind === "requesting" || state.kind === "switching";
  const busyColor = state.kind === "switching" ? "#59EBF2" : "#F2616B";
  return (
    <span className={`notch-ring-cell relative inline-flex h-[50px] w-[50px] items-center justify-center ${selected ? "is-selected" : ""}`}>
      <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} className="absolute" aria-hidden>
        <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke="rgba(255,255,255,0.12)" strokeWidth={stroke} />
        {!busy && state.kind !== "closed" && (
          <circle
            cx={size / 2}
            cy={size / 2}
            r={r}
            fill="none"
            stroke={color}
            strokeWidth={stroke}
            strokeLinecap="round"
            strokeDasharray={`${share * c} ${c}`}
            transform={`rotate(-90 ${size / 2} ${size / 2})`}
            style={{ filter: `drop-shadow(0 0 3px ${color}88)`, transition: "stroke-dasharray 0.4s ease" }}
          />
        )}
        {state.kind === "closed" && (
          <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke="rgba(81,224,140,0.9)" strokeWidth={2.4} />
        )}
      </svg>
      {busy && (
        <svg
          width={size}
          height={size}
          viewBox={`0 0 ${size} ${size}`}
          className="absolute animate-spin"
          style={{ animationDuration: "0.9s" }}
          aria-hidden
        >
          <circle
            cx={size / 2}
            cy={size / 2}
            r={r}
            fill="none"
            stroke={busyColor}
            strokeWidth={2.6}
            strokeLinecap="round"
            strokeDasharray={`${0.72 * c} ${c}`}
          />
        </svg>
      )}
      <AppGlyph glyph={app.glyph} gradient={app.gradient} size={30} />
    </span>
  );
}

export default function NotchDemo() {
  const [isExpanded, setIsExpanded] = useState(true);
  const [theme, setTheme] = useState<Theme>("liquid-glass");
  const [activeTab, setActiveTab] = useState<FeatureTab>("today");
  const [cpuScope, setCpuScope] = useState<CpuScope>("live");
  const [selectedHalo, setSelectedHalo] = useState<string | null>(null);
  const [activeApp, setActiveApp] = useState("Cursor");
  const [trackIndex, setTrackIndex] = useState(0);
  const [isPlaying, setIsPlaying] = useState(true);
  const [progress, setProgress] = useState(0.38);
  const [focusOn, setFocusOn] = useState(false);
  const [portalToast, setPortalToast] = useState(false);
  const [portalBusy, setPortalBusy] = useState(false);
  const [clock, setClock] = useState("Mon 9:41 AM");
  const [cpuLive, setCpuLive] = useState(24);
  const [rowActions, setRowActions] = useState<Record<string, RowAction>>({});
  const [removedRows, setRemovedRows] = useState<Set<string>>(new Set());
  const [selectedGrid, setSelectedGrid] = useState<string | null>(null);
  const [closedWindows, setClosedWindows] = useState<Set<string>>(new Set());
  const [windowActions, setWindowActions] = useState<Record<string, "focusing" | "focused" | "closing" | "closed">>({});
  const [jumpState, setJumpState] = useState<Record<string, "opening" | "opened">>({});
  const scrubRef = useRef<HTMLDivElement>(null);
  const toastTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const actionTimers = useRef<Record<string, ReturnType<typeof setTimeout>[]>>({});
  const glowRef = useRef<HTMLDivElement>(null);
  const [glow, setGlow] = useState({ x: 50, y: 28 });

  const track = TRACKS[trackIndex];
  const isLight = theme === "light";
  const isGlass = theme === "liquid-glass";

  const notchFill = isLight
    ? "rgba(255,255,255,0.88)"
    : isGlass
      ? "rgba(18,22,30,0.42)"
      : "#000000";

  const notchClass = isLight
    ? "bg-white/88 backdrop-blur-2xl text-[#1D1D1F] shadow-[inset_0_1px_0_rgba(255,255,255,0.65)]"
    : isGlass
      ? "notch-clear-glass-shell text-white"
      : "bg-black text-white";

  const secondaryText = isLight ? "text-black/45" : "text-white/55";
  const mutedChip = isLight
    ? "bg-black/[0.06] text-[#1D1D1F]"
    : "bg-white/10 text-white/90";

  const wallpaper = useMemo(() => {
    if (theme === "light") {
      return {
        base: "linear-gradient(165deg, #7EC8F8 0%, #A8D8FF 28%, #D6ECFF 52%, #FFE4D2 78%, #FFD0B8 100%)",
        layers: [
          "radial-gradient(ellipse 70% 50% at 18% 22%, rgba(255,255,255,0.55), transparent 60%)",
          "radial-gradient(ellipse 55% 45% at 82% 18%, rgba(255,190,150,0.45), transparent 55%)",
          "radial-gradient(ellipse 80% 40% at 50% 100%, rgba(255,210,180,0.5), transparent 50%)",
        ],
        menuBar: "bg-white/35 text-[#1D1D1F]",
        window: "bg-white/82 border-white/70",
        windowChrome: "bg-[#F2F2F7]/90",
        dock: "bg-white/45 border-white/60",
      };
    }
    if (theme === "liquid-glass") {
      return {
        base: "linear-gradient(150deg, #5AB8D8 0%, #7BA8E8 22%, #9B90E0 48%, #C8A8E0 72%, #E8C8D8 100%)",
        layers: [
          "radial-gradient(ellipse 60% 50% at 20% 30%, rgba(255,255,255,0.42), transparent 55%)",
          "radial-gradient(ellipse 50% 40% at 75% 25%, rgba(120,220,255,0.38), transparent 50%)",
          "radial-gradient(ellipse 70% 45% at 55% 85%, rgba(180,140,255,0.32), transparent 55%)",
        ],
        menuBar: "bg-white/20 text-white",
        window: "bg-white/25 border-white/35",
        windowChrome: "bg-white/20",
        dock: "bg-white/25 border-white/35",
      };
    }
    return {
      base: "linear-gradient(160deg, #050816 0%, #0B1A3A 22%, #1A1448 48%, #2A1858 68%, #3A2040 85%, #4A2818 100%)",
      layers: [
        "radial-gradient(ellipse 65% 45% at 15% 25%, rgba(80,120,255,0.35), transparent 55%)",
        "radial-gradient(ellipse 55% 40% at 85% 20%, rgba(140,80,255,0.3), transparent 50%)",
        "radial-gradient(ellipse 90% 50% at 50% 100%, rgba(255,140,80,0.28), transparent 55%)",
      ],
      menuBar: "bg-black/25 text-white",
      window: "bg-[#1C1C1E]/80 border-white/10",
      windowChrome: "bg-white/5",
      dock: "bg-white/10 border-white/15",
    };
  }, [theme]);

  useEffect(() => {
    const tick = () => setClock(formatClock(new Date()));
    tick();
    const id = setInterval(tick, 30_000);
    return () => clearInterval(id);
  }, []);

  useEffect(() => {
    if (!isExpanded) return;
    const id = setInterval(() => {
      setCpuLive((v) => {
        const next = v + (Math.random() * 6 - 3);
        return Math.min(48, Math.max(14, Math.round(next)));
      });
    }, 1800);
    return () => clearInterval(id);
  }, [isExpanded]);

  useEffect(() => {
    if (!isPlaying || !isExpanded || activeTab !== "media") return;
    const id = setInterval(() => {
      setProgress((p) => (p >= 0.98 ? 0.02 : p + 0.004));
    }, 400);
    return () => clearInterval(id);
  }, [isPlaying, isExpanded, activeTab]);

  useEffect(() => {
    const timers = actionTimers.current;
    return () => {
      Object.values(timers).forEach((list) => list.forEach(clearTimeout));
      if (toastTimer.current) clearTimeout(toastTimer.current);
    };
  }, []);

  const clearRowTimers = useCallback((id: string) => {
    const list = actionTimers.current[id];
    if (list) {
      list.forEach(clearTimeout);
      actionTimers.current[id] = [];
    }
  }, []);

  const schedule = useCallback((id: string, fn: () => void, ms: number) => {
    const handle = setTimeout(fn, ms);
    actionTimers.current[id] = [...(actionTimers.current[id] ?? []), handle];
  }, []);

  const setExpanded = useCallback((next: boolean) => {
    setIsExpanded((prev) => {
      if (prev === next) return prev;
      if (next) {
        playNotchExpand();
        triggerMascotEvent("wave");
      } else {
        playNotchCollapse();
      }
      return next;
    });
  }, []);

  const toggleExpanded = useCallback(
    (e?: ReactMouseEvent) => {
      e?.stopPropagation();
      setExpanded(!isExpanded);
    },
    [isExpanded, setExpanded]
  );

  const handleThemeChange = (newTheme: Theme) => {
    setTheme(newTheme);
    playThemeSwitch();
    triggerMascotEvent("nod");
  };

  const handleTab = (tab: FeatureTab, e: ReactMouseEvent) => {
    e.stopPropagation();
    playClickPop();
    setActiveTab(tab);
  };

  const handleGlowMove = (e: ReactPointerEvent<HTMLDivElement>) => {
    const el = glowRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    setGlow({
      x: ((e.clientX - rect.left) / rect.width) * 100,
      y: ((e.clientY - rect.top) / rect.height) * 100,
    });
  };

  const startQuit = (id: string) => {
    clearRowTimers(id);
    setRowActions((prev) => ({ ...prev, [id]: { kind: "requesting" } }));
    schedule(
      id,
      () => {
        setRowActions((prev) => ({
          ...prev,
          [id]: { kind: "closing", progress: 0.15 },
        }));
        schedule(
          id,
          () =>
            setRowActions((prev) => ({
              ...prev,
              [id]: { kind: "closing", progress: 0.55 },
            })),
          420
        );
        schedule(
          id,
          () =>
            setRowActions((prev) => ({
              ...prev,
              [id]: { kind: "closing", progress: 0.92 },
            })),
          820
        );
        schedule(
          id,
          () => {
            setRowActions((prev) => ({ ...prev, [id]: { kind: "closed" } }));
            schedule(
              id,
              () => {
                setRemovedRows((prev) => new Set(prev).add(id));
                setRowActions((prev) => {
                  const next = { ...prev };
                  delete next[id];
                  return next;
                });
              },
              900
            );
          },
          1100
        );
      },
      450
    );
  };

  const startSwitch = (id: string) => {
    clearRowTimers(id);
    setRowActions((prev) => ({ ...prev, [id]: { kind: "switching" } }));
    const app = DEMO_APPS.find((a) => a.id === id) ?? HALO_APPS.find((a) => a.id === id) ?? GRID_APPS.find((a) => a.id === id);
    if (app) setActiveApp(app.short);
    schedule(id, () => {
      setRowActions((prev) => {
        const next = { ...prev };
        delete next[id];
        return next;
      });
    }, 900);
  };

  const windowTimers = useRef<Record<string, ReturnType<typeof setTimeout>[]>>({});

  const closeWindowEntry = (id: string) => {
    setWindowActions((prev) => ({ ...prev, [id]: "closing" }));
    const t1 = setTimeout(() => setWindowActions((prev) => ({ ...prev, [id]: "closed" })), 900);
    const t2 = setTimeout(() => {
      setClosedWindows((prev) => new Set(prev).add(id));
      setWindowActions((prev) => {
        const next = { ...prev };
        delete next[id];
        return next;
      });
    }, 1700);
    windowTimers.current[id] = [t1, t2];
  };

  const focusWindowEntry = (id: string, appShort: string) => {
    setWindowActions((prev) => ({ ...prev, [id]: "focusing" }));
    const t1 = setTimeout(() => {
      setWindowActions((prev) => ({ ...prev, [id]: "focused" }));
      setActiveApp(appShort);
    }, 700);
    const t2 = setTimeout(
      () =>
        setWindowActions((prev) => {
          const next = { ...prev };
          delete next[id];
          return next;
        }),
      1900
    );
    windowTimers.current[id] = [t1, t2];
  };

  const jumpToConversation = (id: string, app: string) => {
    playClickPop();
    setJumpState((prev) => ({ ...prev, [id]: "opening" }));
    setTimeout(() => {
      setJumpState((prev) => ({ ...prev, [id]: "opened" }));
      setActiveApp(app);
    }, 650);
    setTimeout(
      () =>
        setJumpState((prev) => {
          const next = { ...prev };
          delete next[id];
          return next;
        }),
      2600
    );
  };

  const restoreDemo = () => {
    setSelectedGrid(null);
    setClosedWindows(new Set());
    setWindowActions({});
    playClickPop();
    Object.keys(actionTimers.current).forEach(clearRowTimers);
    setRemovedRows(new Set());
    setRowActions({});
  };

  const handlePrev = (e: ReactMouseEvent) => {
    e.stopPropagation();
    playClickPop();
    setTrackIndex((i) => (i + TRACKS.length - 1) % TRACKS.length);
    setProgress(0.05);
    setIsPlaying(true);
  };

  const handleNext = (e: ReactMouseEvent) => {
    e.stopPropagation();
    playClickPop();
    setTrackIndex((i) => (i + 1) % TRACKS.length);
    setProgress(0.05);
    setIsPlaying(true);
  };

  const handlePlayPause = (e: ReactMouseEvent) => {
    e.stopPropagation();
    playClickPop();
    setIsPlaying((p) => !p);
  };

  const scrubTo = (clientX: number) => {
    const el = scrubRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const next = Math.min(1, Math.max(0, (clientX - rect.left) / rect.width));
    setProgress(next);
  };

  const handleScrubPointer = (e: ReactPointerEvent<HTMLDivElement>) => {
    e.stopPropagation();
    playClickPop();
    scrubTo(e.clientX);
    const target = e.currentTarget;
    target.setPointerCapture(e.pointerId);
    const move = (ev: PointerEvent) => scrubTo(ev.clientX);
    const up = () => {
      target.releasePointerCapture(e.pointerId);
      window.removeEventListener("pointermove", move);
      window.removeEventListener("pointerup", up);
    };
    window.addEventListener("pointermove", move);
    window.addEventListener("pointerup", up);
  };

  const sendPortalFile = (e: ReactMouseEvent) => {
    e.stopPropagation();
    if (portalBusy) return;
    playClickPop();
    setPortalBusy(true);
    setPortalToast(false);
    window.setTimeout(() => {
      setPortalBusy(false);
      setPortalToast(true);
      if (toastTimer.current) clearTimeout(toastTimer.current);
      toastTimer.current = setTimeout(() => setPortalToast(false), 2200);
    }, 700);
  };

  const liveApps = DEMO_APPS.filter((app) => !removedRows.has(app.id));
  const selectedHaloApp = HALO_APPS.find((a) => a.id === selectedHalo) ?? null;
  const desktopDim = isExpanded ? "opacity-55 blur-[1.5px] scale-[0.99]" : "opacity-100 blur-0";

  const renderRowActions = (id: string) => {
    const state = rowActions[id] ?? { kind: "idle" as const };
    if (state.kind === "switching") {
      return <RowStatusPill label="Opening…" tone="focus" />;
    }
    if (state.kind === "requesting") {
      return <RowStatusPill label="Requesting quit…" tone="danger" />;
    }
    if (state.kind === "closing") {
      return <RowStatusPill label="Closing…" tone="danger" />;
    }
    if (state.kind === "closed") {
      return <RowStatusPill label="Closed ✓" tone="success" />;
    }
    return (
      <div className="flex items-center gap-1">
        <ActionPill title="Switch" tone="focus" onClick={() => startSwitch(id)} />
        <ActionPill title="Quit" tone="danger" onClick={() => startQuit(id)} />
      </div>
    );
  };

  return (
    <div className="relative w-full max-w-full overflow-x-clip">
      <div className="relative rounded-t-[16px] bg-gradient-to-b from-[#3A3A3C] via-[#2C2C2E] to-[#1C1C1E] p-2 shadow-2xl sm:rounded-t-[20px] sm:p-3">
        <div className="pointer-events-none absolute left-1/2 top-1 z-30 h-1 w-10 -translate-x-1/2 rounded-full bg-black/40 sm:top-1.5" />

        <div
          className={`relative overflow-hidden rounded-t-[10px] transition-[min-height] duration-300 sm:rounded-t-[12px] ${
            isExpanded && activeTab === "cpu" && cpuScope === "live" && selectedGrid
              ? "w-full min-h-[900px] sm:min-h-[880px]"
              : isExpanded && (activeTab === "cpu" || activeTab === "ai")
              ? "w-full min-h-[800px] sm:min-h-[780px]"
              : "aspect-[16/10]"
          }`}
        >
          <div
            className="absolute inset-0"
            style={{ background: wallpaper.base }}
            onClick={() => setExpanded(false)}
          >
            {wallpaper.layers.map((layer, i) => (
              <div key={i} className="absolute inset-0" style={{ background: layer }} />
            ))}
            <div
              className="absolute inset-0 opacity-[0.07] mix-blend-overlay"
              style={{
                backgroundImage:
                  "url(\"data:image/svg+xml,%3Csvg viewBox='0 0 200 200' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='4' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E\")",
              }}
            />
          </div>

          <div
            className={`absolute inset-x-0 top-0 z-10 flex h-7 items-center justify-between px-2 text-[10px] backdrop-blur-xl sm:px-3 sm:text-[11px] ${wallpaper.menuBar} transition-all duration-500 ${desktopDim}`}
            onClick={() => setExpanded(false)}
          >
            <div className="flex min-w-0 items-center gap-1.5 sm:gap-2.5">
              <AppleIcon className="h-3 w-3 shrink-0 sm:h-3.5 sm:w-3.5" />
              <span className="truncate font-semibold tracking-tight">{activeApp}</span>
              <div className="hidden items-center gap-2.5 text-[10px] opacity-70 sm:flex">
                <span>File</span>
                <span>Edit</span>
                <span>View</span>
                <span>Window</span>
              </div>
            </div>
            <div className="flex shrink-0 items-center gap-2 sm:gap-2.5">
              <StatusIcons light={isLight && !isGlass} />
              <span className="hidden tabular-nums opacity-90 sm:inline">{clock}</span>
              <span className="tabular-nums opacity-90 sm:hidden">
                {clock.replace(/^(\w+)\s/, "")}
              </span>
            </div>
          </div>

          <div
            className={`absolute left-[6%] top-[18%] z-[5] w-[62%] max-w-[420px] overflow-hidden rounded-xl border shadow-[0_20px_50px_rgba(0,0,0,0.28)] backdrop-blur-2xl transition-all duration-500 sm:left-[10%] sm:top-[20%] sm:w-[55%] ${wallpaper.window} ${desktopDim}`}
            onClick={(e) => {
              e.stopPropagation();
              setExpanded(false);
            }}
          >
            <div className={`flex h-7 items-center gap-1.5 px-3 ${wallpaper.windowChrome}`}>
              <span className="h-2.5 w-2.5 rounded-full bg-[#FF5F57]" />
              <span className="h-2.5 w-2.5 rounded-full bg-[#FEBC2E]" />
              <span className="h-2.5 w-2.5 rounded-full bg-[#28C840]" />
              <span className={`ml-2 truncate text-[10px] ${isLight ? "text-black/50" : "text-white/55"}`}>
                {activeApp === "Cursor" ? "NotchDashboard.swift — Cursor" : `${activeApp}`}
              </span>
            </div>
            <div className="space-y-2 p-3 sm:p-4">
              <div className={`h-2 w-[40%] rounded-full ${isLight ? "bg-black/10" : "bg-white/15"}`} />
              <div className={`h-2 w-[80%] rounded-full ${isLight ? "bg-black/[0.07]" : "bg-white/10"}`} />
              <div className={`h-2 w-[60%] rounded-full ${isLight ? "bg-black/[0.07]" : "bg-white/10"}`} />
            </div>
          </div>

          <div
            className={`absolute bottom-2 left-1/2 z-[5] flex -translate-x-1/2 items-end gap-1 rounded-2xl border px-2 py-1.5 shadow-lg backdrop-blur-2xl transition-all duration-500 sm:bottom-3 sm:gap-1.5 sm:px-2.5 sm:py-2 ${wallpaper.dock} ${desktopDim} ${isExpanded ? "pointer-events-none !opacity-0" : ""}`}
            onClick={(e) => e.stopPropagation()}
          >
            {DOCK_APPS.map((app) => (
              <button
                key={app.name}
                type="button"
                title={app.name}
                onClick={() => {
                  playClickPop();
                  setActiveApp(app.name);
                }}
                className={`flex h-7 w-7 items-center justify-center rounded-[9px] bg-gradient-to-br text-[11px] text-white shadow-sm transition-transform hover:-translate-y-1 sm:h-9 sm:w-9 sm:rounded-[11px] sm:text-sm ${app.gradient} ${
                  activeApp === app.name ? "ring-2 ring-white/70" : ""
                }`}
              >
                <span className="leading-none">{app.glyph}</span>
              </button>
            ))}
          </div>

          <AnimatePresence>
            {!isExpanded && (
              <motion.div
                className="pointer-events-none absolute bottom-14 left-1/2 z-[6] -translate-x-1/2 sm:bottom-16"
                initial={{ opacity: 0, y: 6 }}
                animate={{ opacity: 1, y: 0 }}
                exit={{ opacity: 0, y: 4 }}
              >
                <div
                  className={`rounded-full px-3 py-1 text-[10px] font-medium shadow-md backdrop-blur-md sm:text-[11px] ${
                    isLight ? "bg-white/75 text-[#1D1D1F]" : "bg-black/45 text-white/90"
                  }`}
                >
                  Click notch to expand
                </div>
              </motion.div>
            )}
          </AnimatePresence>

          <div className="absolute left-1/2 top-0 z-20 w-[min(96%,28rem)] -translate-x-1/2 sm:w-[min(94%,30rem)]">
            <motion.div
              ref={glowRef}
              layout
              className={`relative mx-auto cursor-pointer overflow-visible ${notchClass}`}
              style={{
                borderTopLeftRadius: 0,
                borderTopRightRadius: 0,
                width: "100%",
                ["--glow-x" as string]: `${glow.x}%`,
                ["--glow-y" as string]: `${glow.y}%`,
              }}
              animate={{
                borderBottomLeftRadius: isExpanded ? 22 : 16,
                borderBottomRightRadius: isExpanded ? 22 : 16,
                height: isExpanded ? "auto" : 30,
                minHeight: isExpanded ? 220 : 30,
              }}
              transition={notchSpring}
              onClick={toggleExpanded}
              onPointerMove={isGlass ? handleGlowMove : undefined}
            >
              <NotchEar side="left" fill={notchFill} />
              <NotchEar side="right" fill={notchFill} />

              {isGlass && isExpanded && <div className="notch-ambient-glow pointer-events-none absolute inset-0" />}

              <div className="pointer-events-none absolute left-1/2 top-[5px] z-30 h-[6px] w-[6px] -translate-x-1/2 rounded-full bg-[#1a1a1a] shadow-[inset_0_0_0_1px_rgba(255,255,255,0.12)]">
                <div className="absolute left-1/2 top-1/2 h-[2.5px] w-[2.5px] -translate-x-1/2 -translate-y-1/2 rounded-full bg-[#2a3a55]" />
              </div>

              <AnimatePresence mode="wait" initial={false}>
                {!isExpanded ? (
                  <motion.div
                    key="collapsed"
                    className="relative flex h-[30px] items-center justify-between px-3.5 pt-0.5"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                    transition={{ duration: 0.15 }}
                  >
                    <div className="flex items-center gap-1.5">
                      <AppGlyph glyph="▣" gradient="from-[#1D1D1F] to-[#52525B]" size={16} />
                      <span className="text-[10px] font-semibold text-white/85">6 AI</span>
                    </div>
                    <div className="w-4" />
                    <div className={`flex items-center gap-1.5 text-[10px] ${secondaryText}`}>
                      <span className="tabular-nums font-medium">{cpuLive}%</span>
                      <span className="tabular-nums font-medium">78%</span>
                    </div>
                  </motion.div>
                ) : (
                  <motion.div
                    key="expanded"
                    className="relative px-2 pb-2.5 pt-3 sm:px-2.5 sm:pb-3 sm:pt-3.5"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                    transition={{ duration: 0.18 }}
                    onClick={(e) => e.stopPropagation()}
                  >
                    {/* Top status strip */}
                    <div className="mb-2 flex items-center gap-1 overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden sm:gap-1.5">
                      <div className="flex shrink-0 items-center gap-1.5">
                        <span className="h-1.5 w-1.5 rounded-full bg-emerald-400 shadow-[0_0_6px_rgba(52,211,153,0.8)]" />
                        <span className="text-[11px] font-semibold text-white/92">Notchi</span>
                      </div>
                      <span className="notch-status-badge">
                        <span aria-hidden>🔋</span> 78%
                      </span>
                      <span className="notch-status-badge">
                        <span aria-hidden>☁</span> 11°
                      </span>
                      <span className="notch-status-badge text-amber-300">
                        <span aria-hidden>🔔</span> 6
                      </span>
                      <span className="notch-status-badge text-[#C4A0FF]">
                        <span aria-hidden>✦</span> AI Live 6
                      </span>
                      <div className="ml-auto flex shrink-0 items-center gap-0.5">
                        <button
                          type="button"
                          aria-label="Toggle Do Not Disturb"
                          onClick={(e) => {
                            e.stopPropagation();
                            playClickPop();
                            setFocusOn((v) => !v);
                          }}
                          className={`flex h-5 w-5 items-center justify-center rounded-full text-[10px] ${
                            focusOn ? "bg-violet-500/30 text-violet-200" : mutedChip
                          }`}
                        >
                          ☾
                        </button>
                        <button
                          type="button"
                          aria-label="Settings"
                          className={`flex h-5 w-5 items-center justify-center rounded-full text-[10px] ${mutedChip}`}
                          onClick={(e) => e.stopPropagation()}
                        >
                          ⚙
                        </button>
                        <button
                          type="button"
                          aria-label="Collapse notch"
                          onClick={toggleExpanded}
                          className={`flex h-5 w-5 items-center justify-center rounded-full ${mutedChip}`}
                        >
                          <svg className="h-3 w-3" viewBox="0 0 12 12" fill="none" stroke="currentColor" strokeWidth="1.6">
                            <path d="M3 7.5L6 4.5L9 7.5" strokeLinecap="round" />
                          </svg>
                        </button>
                      </div>
                    </div>

                    {/* Pill tab switcher */}
                    <div className="mb-2 flex items-center gap-1 overflow-x-auto rounded-full bg-white/[0.08] p-0.5 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
                      {(
                        [
                          ["today", "Today"],
                          ["cpu", "CPU"],
                          ["ai", "AI"],
                          ["media", "Media"],
                          ["portal", "Portal"],
                        ] as const
                      ).map(([id, label]) => (
                        <button
                          key={id}
                          type="button"
                          onClick={(e) => handleTab(id, e)}
                          className={`shrink-0 rounded-full px-2.5 py-1.5 text-[10px] font-semibold transition-colors sm:px-3 ${
                            activeTab === id
                              ? "notch-clear-tab-pill text-white"
                              : "text-white/50 hover:text-white/75"
                          }`}
                        >
                          {label}
                        </button>
                      ))}
                    </div>

                    <p className="mb-2 text-center text-[9px] font-medium text-white/40 sm:text-[10px]">
                      Click any tab, switch 24h/7d, or test Quit
                    </p>

                    <AnimatePresence mode="wait">
                      {activeTab === "today" && (
                        <motion.div
                          key="today"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          transition={{ duration: 0.15 }}
                          className="space-y-2"
                        >
                          {/* App icon halo dock */}
                          <FrostCard className="p-2">
                            <div className="mb-1.5 flex items-center justify-between">
                              <SectionLabel text="App runtime" />
                              <span className="text-[9px] font-bold text-white/50">24h</span>
                            </div>
                            <div className="flex gap-2 overflow-x-auto pb-0.5 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
                              {HALO_APPS.map((app) => {
                                const selected = selectedHalo === app.id;
                                return (
                                  <button
                                    key={app.id}
                                    type="button"
                                    onClick={() => {
                                      playClickPop();
                                      setSelectedHalo((cur) => (cur === app.id ? null : app.id));
                                    }}
                                    className="flex w-[52px] shrink-0 flex-col items-center gap-1"
                                  >
                                    <span
                                      className="relative flex h-10 w-10 items-center justify-center rounded-full"
                                      style={{
                                        background: `conic-gradient(${app.ring}, ${app.ring}55, ${app.ring})`,
                                        padding: 2,
                                        opacity: selected ? 1 : 0.75,
                                      }}
                                    >
                                      <span className="flex h-full w-full items-center justify-center rounded-full bg-[#0E0F13]">
                                        <AppGlyph glyph={app.glyph} gradient={app.gradient} size={28} />
                                      </span>
                                    </span>
                                    <span className="text-[8.5px] font-bold tabular-nums text-white/70">
                                      {app.runtime24h}
                                    </span>
                                  </button>
                                );
                              })}
                            </div>
                            <AnimatePresence>
                              {selectedHaloApp && (
                                <motion.div
                                  initial={{ opacity: 0, height: 0 }}
                                  animate={{ opacity: 1, height: "auto" }}
                                  exit={{ opacity: 0, height: 0 }}
                                  className="mt-2 overflow-hidden"
                                >
                                  <div className="flex items-center gap-2 rounded-[10px] border border-white/[0.18] bg-white/[0.07] px-2.5 py-1.5">
                                    <AppGlyph
                                      glyph={selectedHaloApp.glyph}
                                      gradient={selectedHaloApp.gradient}
                                      size={18}
                                    />
                                    <div className="min-w-0 flex-1">
                                      <p className="truncate text-[11px] font-semibold text-white">
                                        {selectedHaloApp.name}
                                      </p>
                                      <p className="truncate text-[9.5px] text-white/55">
                                        24h {selectedHaloApp.runtime24h} · 7d {selectedHaloApp.runtime7d} ·{" "}
                                        {selectedHaloApp.ram}
                                      </p>
                                    </div>
                                    <EnergyPill tier={selectedHaloApp.energy} />
                                  </div>
                                </motion.div>
                              )}
                            </AnimatePresence>
                          </FrostCard>

                          {/* 2-column bento */}
                          <div className="grid grid-cols-2 gap-2">
                            <FrostCard className="min-h-[88px] p-2.5">
                              <div className="mb-1.5 flex items-center justify-between gap-1">
                                <SectionLabel text="Energy & OS" />
                                <EnergyPill tier="Low" />
                              </div>
                              <div className="flex items-center gap-2.5">
                                <div className="relative h-11 w-11 shrink-0">
                                  <svg className="h-full w-full -rotate-90" viewBox="0 0 44 44">
                                    <circle cx="22" cy="22" r="17" fill="none" stroke="rgba(255,255,255,0.08)" strokeWidth="5" />
                                    <circle
                                      cx="22"
                                      cy="22"
                                      r="17"
                                      fill="none"
                                      stroke="#51E08C"
                                      strokeWidth="5"
                                      strokeLinecap="round"
                                      strokeDasharray={`${(cpuLive / 100) * 106.8} 106.8`}
                                    />
                                  </svg>
                                  <span className="absolute inset-0 flex items-center justify-center text-[10px] font-bold tabular-nums text-white">
                                    {cpuLive}%
                                  </span>
                                </div>
                                <div className="min-w-0">
                                  <p className="text-[11px] font-semibold text-white/85">RAM 41%</p>
                                  <p className="truncate text-[10px] text-white/55">Cursor · 620 MB</p>
                                </div>
                              </div>
                            </FrostCard>

                            <FrostCard className="min-h-[88px] p-2.5">
                              <div className="mb-1.5 flex items-center justify-between gap-1">
                                <SectionLabel text="Upcoming" />
                                <span className="text-[9.5px] font-bold text-[#FF9E47]">2 due</span>
                              </div>
                              <div className="space-y-1.5">
                                <div className="flex items-center gap-1.5">
                                  <span className="h-1.5 w-1.5 shrink-0 rounded-full bg-[#FF9E47]" />
                                  <p className="truncate text-[11px] font-semibold text-white">
                                    In 25m · Product Sync
                                  </p>
                                </div>
                                <div className="flex items-center gap-1.5">
                                  <span className="h-1.5 w-1.5 shrink-0 rounded-full bg-[#59B8FF]" />
                                  <p className="truncate text-[11px] font-semibold text-white">
                                    In 2h · Design Review
                                  </p>
                                </div>
                              </div>
                            </FrostCard>
                          </div>

                          {/* Groups strip */}
                          <FrostCard className="space-y-2 px-2.5 py-2">
                            <ShareBar
                              segments={GROUPS.map((g) => ({
                                id: g.id,
                                color: g.color,
                                share: g.share,
                                label: g.label,
                              }))}
                            />
                            <div className="flex flex-wrap gap-1.5">
                              {GROUPS.map((g) => (
                                <span
                                  key={g.id}
                                  className="inline-flex items-center gap-1 rounded-full bg-white/[0.07] px-2 py-0.5 text-[9.5px] font-semibold text-white/75"
                                >
                                  <span
                                    className="h-1.5 w-1.5 rounded-full"
                                    style={{ background: g.color }}
                                  />
                                  {g.label} · {g.count} · {g.mem}
                                </span>
                              ))}
                            </div>
                          </FrostCard>

                          <div className="flex items-center gap-1.5 rounded-[10px] border border-white/[0.18] bg-white/[0.07] px-2 py-1.5">
                            <span className="text-[10px] text-[#FF9E47]">💡</span>
                            <p className="truncate text-[10.5px] font-medium text-white/62">
                              Quit idle AI tabs to reclaim ~1.4 GB RAM
                            </p>
                          </div>
                        </motion.div>
                      )}

                      {activeTab === "cpu" && (
                        <motion.div
                          key="cpu"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          transition={{ duration: 0.15 }}
                          className="space-y-2"
                        >
                          <div className="flex items-center gap-2">
                            <SectionLabel text="Apps & Energy" />
                            <span className="ml-auto text-[10.5px] font-bold tabular-nums text-white/70">
                              {cpuLive}% · Mem 41%
                            </span>
                            <div className="flex rounded-full bg-white/[0.08] p-0.5">
                              {(["live", "24h", "7d"] as const).map((scope) => (
                                <button
                                  key={scope}
                                  type="button"
                                  onClick={() => {
                                    playClickPop();
                                    setCpuScope(scope);
                                  }}
                                  className={`rounded-full px-2 py-0.5 text-[9.5px] font-bold capitalize ${
                                    cpuScope === scope
                                      ? "notch-clear-tab-pill text-white"
                                      : "text-white/70"
                                  }`}
                                >
                                  {scope === "live" ? "Live" : scope}
                                </button>
                              ))}
                            </div>
                          </div>

                          {cpuScope === "live" && (() => {
                            const gridApps = GRID_APPS.filter((a) => !removedRows.has(a.id));
                            const groups = GRID_GROUPS.map((g) => ({
                              ...g,
                              color: CAT[g.id],
                              memMB: gridApps.filter((a) => a.category === g.id).reduce((sum, a) => sum + a.memMB, 0),
                            })).filter((g) => g.memMB > 0);
                            const fmt = (mb: number) => (mb >= 1024 ? `${(mb / 1024).toFixed(1)}G` : `${Math.round(mb)}M`);
                            const selectedApp = gridApps.find((a) => a.id === selectedGrid) ?? null;
                            return (
                            <>
                              <FrostCard className="space-y-2 p-2.5">
                                <div className="flex items-center justify-between">
                                  <SectionLabel text="Grouped consumption" />
                                  <span className="text-[9.5px] font-semibold tabular-nums text-white/50">
                                    {gridApps.length} apps running
                                  </span>
                                </div>
                                <ShareBar
                                  segments={groups.map((g) => ({
                                    id: g.id,
                                    color: g.color,
                                    share: g.memMB,
                                    label: g.label,
                                  }))}
                                />
                                <div className="flex flex-wrap gap-x-2.5 gap-y-1">
                                  {groups.map((g) => (
                                    <span
                                      key={g.id}
                                      className="inline-flex shrink-0 items-center gap-1 whitespace-nowrap text-[10px] font-semibold text-white/85"
                                    >
                                      <span
                                        className="h-1.5 w-1.5 rounded-full"
                                        style={{ background: g.color }}
                                      />
                                      {g.label} {fmt(g.memMB)}
                                    </span>
                                  ))}
                                </div>
                              </FrostCard>

                              <div className="grid grid-cols-5 gap-x-1 gap-y-1.5" data-testid="cpu-icon-ring-grid">
                                <AnimatePresence initial={false}>
                                  {gridApps.map((app) => {
                                    const state = rowActions[app.id] ?? { kind: "idle" as const };
                                    const selected = selectedGrid === app.id;
                                    return (
                                      <motion.button
                                        key={app.id}
                                        type="button"
                                        layout
                                        initial={{ opacity: 0, scale: 0.9 }}
                                        animate={{ opacity: 1, scale: 1 }}
                                        exit={{ opacity: 0, scale: 0.6 }}
                                        data-app={app.id}
                                        aria-pressed={selected}
                                        aria-label={`${app.name} · ${app.mem} · ${app.uptime}`}
                                        title={`${app.name} · ${app.mem} · ${app.energy} Energy`}
                                        onClick={(e) => {
                                          e.stopPropagation();
                                          playClickPop();
                                          setSelectedGrid(selected ? null : app.id);
                                        }}
                                        className={`notch-ring-button flex min-w-0 flex-col items-center gap-0.5 rounded-[12px] px-0.5 py-1 ${selected ? "bg-white/[0.10]" : ""}`}
                                      >
                                        <ConsumptionRing app={app} state={state} selected={selected} />
                                        <span className="w-full truncate text-center text-[9.5px] font-semibold text-white/92">
                                          {app.short}
                                        </span>
                                        <span className="w-full truncate text-center text-[7.5px] font-medium tabular-nums text-white/50 sm:text-[8.5px]">
                                          {app.mem} · {app.uptime}
                                        </span>
                                      </motion.button>
                                    );
                                  })}
                                </AnimatePresence>
                              </div>

                              {!selectedApp && (
                                <p className="text-center text-[9.5px] font-medium text-white/45">
                                  Tap an app icon to Switch, Quit, or close one Chrome profile
                                </p>
                              )}

                              <AnimatePresence initial={false}>
                                {selectedApp && (() => {
                                  const app = selectedApp;
                                  const state = rowActions[app.id] ?? { kind: "idle" as const };
                                  const windows = (APP_WINDOWS[app.id] ?? []).filter((w) => !closedWindows.has(w.id));
                                  const isBrowser = app.multi === "browser" || app.id === "safari";
                                  const memLabel = app.memMB >= 1024 ? `${(app.memMB / 1024).toFixed(1)} GB` : `${app.memMB} MB`;
                                  return (
                                    <motion.div
                                      key={`inspector-${app.id}`}
                                      data-testid="cpu-inspector"
                                      initial={{ opacity: 0, y: -6, height: 0 }}
                                      animate={{ opacity: 1, y: 0, height: "auto" }}
                                      exit={{ opacity: 0, y: -4, height: 0 }}
                                      transition={{ duration: 0.22 }}
                                      className="overflow-hidden"
                                    >
                                      <FrostCard className="notch-inspector space-y-2 p-2.5">
                                        <div className="flex items-center gap-2">
                                          <AppGlyph glyph={app.glyph} gradient={app.gradient} size={26} />
                                          <div className="min-w-0 flex-1">
                                            <p className="truncate text-[12.5px] font-bold text-white">{app.name}</p>
                                            <p className="truncate text-[10px] font-medium tabular-nums text-white/55">
                                              {memLabel} · {app.uptime} today · {app.energy} Energy
                                            </p>
                                          </div>
                                          <button
                                            type="button"
                                            aria-label="Close inspector"
                                            onClick={(e) => {
                                              e.stopPropagation();
                                              playClickPop();
                                              setSelectedGrid(null);
                                            }}
                                            className="flex h-[22px] w-[22px] items-center justify-center rounded-full bg-white/10 text-[10px] font-bold text-white/70 hover:bg-white/20"
                                          >
                                            ✕
                                          </button>
                                        </div>

                                        {state.kind === "idle" ? (
                                          <div className="flex items-center gap-1.5">
                                            <ActionPill title="Switch" tone="focus" onClick={() => startSwitch(app.id)} />
                                            <ActionPill title="Quit App" tone="danger" onClick={() => startQuit(app.id)} />
                                          </div>
                                        ) : state.kind === "switching" ? (
                                          <RowStatusPill label={`Switching to ${app.short}…`} tone="focus" />
                                        ) : state.kind === "requesting" ? (
                                          <RowStatusPill label="Requesting quit…" tone="danger" />
                                        ) : state.kind === "closing" ? (
                                          <RowStatusPill label="Closing…" tone="danger" />
                                        ) : (
                                          <RowStatusPill label="Closed ✓" tone="success" />
                                        )}

                                        {windows.length > 0 && (
                                          <div className="space-y-1">
                                            <SectionLabel text={isBrowser ? "Profiles & Windows" : "Open Windows"} />
                                            <AnimatePresence initial={false}>
                                              {windows.map((w) => {
                                                const ws = windowActions[w.id];
                                                return (
                                                  <motion.div
                                                    key={w.id}
                                                    layout
                                                    initial={{ opacity: 0 }}
                                                    animate={{ opacity: 1 }}
                                                    exit={{ opacity: 0, height: 0 }}
                                                    className="flex items-center gap-1.5 overflow-hidden rounded-[8px] bg-white/[0.05] px-2 py-1.5"
                                                  >
                                                    <div className="min-w-0 flex-1">
                                                      <p className="truncate text-[10.5px] font-semibold text-white/90">{w.title}</p>
                                                      {w.tabs !== undefined && (
                                                        <p className="text-[9px] font-medium text-white/45">
                                                          {w.tabs} tab{w.tabs === 1 ? "" : "s"}
                                                        </p>
                                                      )}
                                                    </div>
                                                    {ws === "focusing" ? (
                                                      <RowStatusPill label="Focusing…" tone="focus" />
                                                    ) : ws === "focused" ? (
                                                      <RowStatusPill label="Focused ✓" tone="success" />
                                                    ) : ws === "closing" ? (
                                                      <RowStatusPill label={w.profile ? "Closing profile…" : "Closing window…"} tone="danger" />
                                                    ) : ws === "closed" ? (
                                                      <RowStatusPill label="Closed ✓" tone="success" />
                                                    ) : (
                                                      <div className="flex items-center gap-1">
                                                        <ActionPill title="Focus" tone="focus" onClick={() => focusWindowEntry(w.id, app.short)} />
                                                        <ActionPill
                                                          title="Close"
                                                          tone="danger"
                                                          onClick={() => closeWindowEntry(w.id)}
                                                        />
                                                      </div>
                                                    )}
                                                  </motion.div>
                                                );
                                              })}
                                            </AnimatePresence>
                                          </div>
                                        )}
                                      </FrostCard>
                                    </motion.div>
                                  );
                                })()}
                              </AnimatePresence>

                              {(removedRows.size > 0 || closedWindows.size > 0) && (
                                <button
                                  type="button"
                                  onClick={restoreDemo}
                                  className="text-[10px] font-semibold text-[#59EBF2] underline-offset-2 hover:underline"
                                >
                                  Restore demo
                                </button>
                              )}
                            </>
                            );
                          })()}

                          {cpuScope === "24h" && (
                            <>
                              <FrostCard className="space-y-2 p-2.5">
                                <div className="flex items-end justify-between">
                                  <div>
                                    <p className="text-[10px] font-semibold text-white/45">24h Total</p>
                                    <p className="text-[16px] font-bold tabular-nums text-white">13h 05m</p>
                                  </div>
                                  <div className="text-right">
                                    <p className="text-[10px] font-semibold text-white/45">Active</p>
                                    <p className="text-[13px] font-bold tabular-nums text-[#51E08C]">9h 42m</p>
                                  </div>
                                </div>
                                <div className="flex h-10 items-end gap-px">
                                  {HOURLY_24H.map((h, i) => (
                                    <div
                                      key={i}
                                      className="min-w-0 flex-1 rounded-t-[2px]"
                                      style={{
                                        height: `${Math.max(12, h * 100)}%`,
                                        background:
                                          i % 4 === 0
                                            ? CAT.ai
                                            : i % 3 === 0
                                              ? CAT.dev
                                              : i % 2 === 0
                                                ? CAT.browsers
                                                : CAT.media,
                                        opacity: 0.35 + h * 0.65,
                                      }}
                                    />
                                  ))}
                                </div>
                              </FrostCard>
                              <div className="space-y-1">
                                {DEMO_APPS.map((app) => (
                                  <div
                                    key={app.id}
                                    className="flex items-center gap-2 rounded-lg bg-white/[0.04] px-2 py-1.5"
                                  >
                                    <AppGlyph glyph={app.glyph} gradient={app.gradient} size={28} />
                                    <div className="min-w-0 flex-1">
                                      <div className="mb-1 flex items-center gap-1.5">
                                        <p className="truncate text-[12px] font-semibold text-white">
                                          {app.short}
                                        </p>
                                        <span className="text-[11px] font-bold tabular-nums text-white/90">
                                          {app.runtime24h}
                                        </span>
                                      </div>
                                      <div className="h-1.5 rounded-full bg-white/[0.08]">
                                        <div
                                          className="h-full rounded-full"
                                          style={{
                                            width: `${app.share * 100}%`,
                                            background: `linear-gradient(90deg, ${CAT[app.category]}, ${CAT[app.category]}88)`,
                                          }}
                                        />
                                      </div>
                                    </div>
                                  </div>
                                ))}
                              </div>
                            </>
                          )}

                          {cpuScope === "7d" && (
                            <>
                              <FrostCard className="space-y-2 p-2.5">
                                <div className="flex items-end justify-between">
                                  <div>
                                    <p className="text-[10px] font-semibold text-white/45">7-Day Total</p>
                                    <p className="text-[16px] font-bold tabular-nums text-white">81h 32m</p>
                                  </div>
                                  <span className="rounded-full bg-[#B88CFF]/20 px-2 py-0.5 text-[10px] font-bold text-[#B88CFF]">
                                    AI 34%
                                  </span>
                                </div>
                                <div className="flex h-[52px] items-end gap-1.5">
                                  {WEEKLY_7D.map((d) => {
                                    const total = d.ai + d.dev + d.browsers + d.media;
                                    return (
                                      <div key={d.day} className="flex min-w-0 flex-1 flex-col items-center gap-1">
                                        <div
                                          className="flex w-full flex-col-reverse overflow-hidden rounded-[3px]"
                                          style={{ height: `${(total / 12) * 100}%`, minHeight: 16 }}
                                        >
                                          <div style={{ height: `${(d.media / total) * 100}%`, background: CAT.media }} />
                                          <div style={{ height: `${(d.browsers / total) * 100}%`, background: CAT.browsers }} />
                                          <div style={{ height: `${(d.dev / total) * 100}%`, background: CAT.dev }} />
                                          <div style={{ height: `${(d.ai / total) * 100}%`, background: CAT.ai }} />
                                        </div>
                                        <span className="text-[8px] font-semibold text-white/45">{d.day}</span>
                                      </div>
                                    );
                                  })}
                                </div>
                              </FrostCard>
                              <div className="space-y-1">
                                {DEMO_APPS.map((app) => (
                                  <div
                                    key={app.id}
                                    className="flex items-center gap-2 rounded-lg bg-white/[0.04] px-2 py-1.5"
                                  >
                                    <AppGlyph glyph={app.glyph} gradient={app.gradient} size={28} />
                                    <div className="min-w-0 flex-1">
                                      <div className="mb-1 flex items-center justify-between gap-2">
                                        <p className="truncate text-[12px] font-semibold text-white">
                                          {app.short}
                                        </p>
                                        <div className="text-right">
                                          <p className="text-[11px] font-bold tabular-nums text-white/90">
                                            {app.runtime7d}
                                          </p>
                                          <p className="text-[9px] text-white/45">{app.dailyAvg}</p>
                                        </div>
                                      </div>
                                      <div className="h-1.5 rounded-full bg-white/[0.08]">
                                        <div
                                          className="h-full rounded-full"
                                          style={{
                                            width: `${app.share * 100}%`,
                                            background: `linear-gradient(90deg, ${CAT[app.category]}, ${CAT[app.category]}88)`,
                                          }}
                                        />
                                      </div>
                                    </div>
                                  </div>
                                ))}
                              </div>
                            </>
                          )}
                        </motion.div>
                      )}

                      {activeTab === "ai" && (
                        <motion.div
                          key="ai"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          transition={{ duration: 0.15 }}
                          className="space-y-2"
                        >
                          <FrostCard className="flex min-h-[74px] items-center gap-2.5 p-2.5">
                            <OrbitalPulse active />
                            <div className="min-w-0">
                              <p className="text-[12.5px] font-bold text-white">6 AI Live · 1.4 GB</p>
                              <p className="text-[10.5px] text-white/55">Low Energy</p>
                              <div className="mt-1">
                                <EnergyPill tier="Low" />
                              </div>
                            </div>
                            <div className="ml-auto hidden w-[140px] space-y-1 sm:block">
                              <ShareBar
                                segments={AI_APPS.slice(0, 4).map((a, i) => ({
                                  id: a.id,
                                  color: [CAT.ai, CAT.dev, CAT.browsers, CAT.media][i],
                                  share: a.share,
                                  label: a.name,
                                }))}
                              />
                              <div className="flex gap-2 text-[9px] font-semibold text-white/65">
                                <span>Grok</span>
                                <span>Cursor</span>
                                <span>ChatGPT</span>
                              </div>
                            </div>
                          </FrostCard>

                          <div className="grid grid-cols-2 gap-1.5">
                            {AI_APPS.map((app) => (
                              <FrostCard key={app.id} className="min-h-[58px] p-2">
                                <div className="flex items-start gap-1.5">
                                  <AppGlyph glyph={app.glyph} gradient={app.gradient} size={20} />
                                  <div className="min-w-0 flex-1">
                                    <div className="flex items-center gap-1">
                                      <p className="truncate text-[11.5px] font-semibold text-white">
                                        {app.name}
                                      </p>
                                      <EnergyPill tier={app.energy} />
                                    </div>
                                    <p className="mt-0.5 truncate text-[9.5px] text-white/50">
                                      {app.ram} · {app.runtime}
                                    </p>
                                  </div>
                                </div>
                              </FrostCard>
                            ))}
                          </div>

                          <FrostCard className="space-y-1.5 p-2" >
                            <div className="flex items-center gap-1.5 px-0.5" data-testid="ai-conversations">
                              <SectionLabel text="Active Conversations" />
                              <span className="rounded-full bg-white/[0.08] px-1.5 py-0.5 text-[9px] font-bold text-white/55">
                                {CONVERSATIONS.length}
                              </span>
                              <span className="ml-auto inline-flex items-center gap-1 text-[9px] font-semibold text-emerald-300/90">
                                <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-emerald-400" /> Live
                              </span>
                            </div>
                            {CONVERSATIONS.map((c) => {
                              const js = jumpState[c.id];
                              const dot = c.state === "Thinking" ? "#FF9E47" : c.state === "Loaded" ? "#59B8FF" : "#51E08C";
                              return (
                                <div
                                  key={c.id}
                                  className="notch-conv-row flex items-center gap-2 rounded-[10px] bg-white/[0.06] px-2 py-1.5"
                                >
                                  <span className="relative inline-flex shrink-0">
                                    <AppGlyph glyph={c.glyph} gradient={c.gradient} size={22} />
                                    <span
                                      className="absolute -right-0.5 -top-0.5 h-[7px] w-[7px] rounded-full ring-1 ring-black/40"
                                      style={{ background: dot }}
                                    />
                                  </span>
                                  <div className="min-w-0 flex-1">
                                    <p className="truncate text-[11.5px] font-semibold text-white">{c.title}</p>
                                    <p className="truncate text-[9.5px] text-white/50">
                                      {c.summary} · {c.state}
                                    </p>
                                  </div>
                                  {js === "opening" ? (
                                    <RowStatusPill label="Opening…" tone="focus" />
                                  ) : js === "opened" ? (
                                    <RowStatusPill label={"Opened in " + c.app + " ✓"} tone="success" />
                                  ) : (
                                    <ActionPill title="Open ↗" tone="focus" onClick={() => jumpToConversation(c.id, c.app)} />
                                  )}
                                </div>
                              );
                            })}
                          </FrostCard>
                        </motion.div>
                      )}

                      {activeTab === "media" && (
                        <motion.div
                          key="media"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          transition={{ duration: 0.15 }}
                          className="space-y-2"
                        >
                          <FrostCard className="p-2.5">
                            <div className="flex gap-2.5">
                              <div
                                className={`h-12 w-12 shrink-0 rounded-lg bg-gradient-to-br shadow-inner sm:h-14 sm:w-14 ${track.art}`}
                              >
                                <div className="flex h-full w-full items-center justify-center">
                                  <div className="h-4 w-4 rounded-full bg-black/25 ring-2 ring-white/25" />
                                </div>
                              </div>
                              <div className="min-w-0 flex-1">
                                <div className="flex items-start justify-between gap-2">
                                  <div className="min-w-0">
                                    <p className="truncate text-[12px] font-semibold sm:text-[13px]">
                                      {track.title}
                                    </p>
                                    <p className={`truncate text-[10px] sm:text-[11px] ${secondaryText}`}>
                                      {track.artist}
                                    </p>
                                  </div>
                                  <Waveform playing={isPlaying} colorClass="bg-white" />
                                </div>
                                <div
                                  ref={scrubRef}
                                  className="mt-2 h-1.5 cursor-pointer rounded-full bg-white/15"
                                  onPointerDown={handleScrubPointer}
                                >
                                  <div
                                    className="relative h-full rounded-full bg-gradient-to-r from-rose-400 to-violet-500"
                                    style={{ width: `${progress * 100}%` }}
                                  >
                                    <span className="absolute -right-1.5 top-1/2 h-3 w-3 -translate-y-1/2 rounded-full bg-white shadow" />
                                  </div>
                                </div>
                                <div className={`mt-1 flex justify-between text-[9px] tabular-nums ${secondaryText}`}>
                                  <span>{formatMmSs(progress * track.duration)}</span>
                                  <span>{formatMmSs(track.duration)}</span>
                                </div>
                              </div>
                            </div>
                            <div className="mt-2 flex items-center justify-center gap-5">
                              <button type="button" className={secondaryText} onClick={handlePrev} aria-label="Previous">
                                <svg className="h-4 w-4" fill="currentColor" viewBox="0 0 24 24">
                                  <path d="M6 6h2v12H6zm3.5 6l8.5 6V6z" />
                                </svg>
                              </button>
                              <button
                                type="button"
                                className="flex h-9 w-9 items-center justify-center rounded-full bg-white text-[#1D1D1F]"
                                onClick={handlePlayPause}
                                aria-label={isPlaying ? "Pause" : "Play"}
                              >
                                {isPlaying ? (
                                  <svg className="h-4 w-4" fill="currentColor" viewBox="0 0 24 24">
                                    <path d="M6 5h4v14H6zm8 0h4v14h-4z" />
                                  </svg>
                                ) : (
                                  <svg className="ml-0.5 h-4 w-4" fill="currentColor" viewBox="0 0 24 24">
                                    <path d="M8 5v14l11-7z" />
                                  </svg>
                                )}
                              </button>
                              <button type="button" className={secondaryText} onClick={handleNext} aria-label="Next">
                                <svg className="h-4 w-4" fill="currentColor" viewBox="0 0 24 24">
                                  <path d="M6 18l8.5-6L6 6v12zM16 6v12h2V6h-2z" />
                                </svg>
                              </button>
                            </div>
                          </FrostCard>
                        </motion.div>
                      )}

                      {activeTab === "portal" && (
                        <motion.div
                          key="portal"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          className="space-y-2.5"
                        >
                          <FrostCard className="flex items-center gap-2 p-2.5">
                            <span className="h-2 w-2 rounded-full bg-emerald-400" />
                            <div className="min-w-0">
                              <p className="text-[13px] font-semibold text-white">iPhone 17 Pro</p>
                              <p className="text-[11.5px] text-white/60">Connected · Local drop</p>
                            </div>
                          </FrostCard>
                          <button
                            type="button"
                            onClick={sendPortalFile}
                            className="flex w-full items-center justify-center gap-2 rounded-xl border border-dashed border-white/20 bg-white/5 px-3 py-3 text-[11px] font-medium text-white/85 transition-colors hover:bg-white/10"
                          >
                            {portalBusy ? "Sending…" : "Drop files or click Send Photo"}
                          </button>
                          <AnimatePresence>
                            {portalToast && (
                              <motion.div
                                initial={{ opacity: 0, y: 6, scale: 0.96 }}
                                animate={{ opacity: 1, y: 0, scale: 1 }}
                                exit={{ opacity: 0, y: 4 }}
                                className="rounded-lg bg-emerald-400/20 px-3 py-2 text-center text-[11px] font-medium text-emerald-100"
                              >
                                IMG_4821.HEIC received
                              </motion.div>
                            )}
                          </AnimatePresence>
                        </motion.div>
                      )}
                    </AnimatePresence>
                  </motion.div>
                )}
              </AnimatePresence>
            </motion.div>
          </div>
        </div>
      </div>

      <div className="relative h-3 rounded-b-md bg-gradient-to-b from-[#1C1C1E] to-[#0A0A0A] sm:h-4 sm:rounded-b-lg">
        <div className="absolute inset-x-[18%] top-0 h-px bg-white/10" />
      </div>
      <div className="mx-auto h-1.5 w-full rounded-b-xl bg-gradient-to-b from-[#2A2A2C] to-[#111] shadow-md" />

      <div className="mt-6 flex flex-wrap justify-center gap-2">
        {(["liquid-glass", "dark", "light"] as Theme[]).map((t) => (
          <button
            key={t}
            type="button"
            onClick={() => handleThemeChange(t)}
            className={`rounded-full px-4 py-2 text-sm font-medium transition-all ${
              theme === t
                ? "bg-[#1D1D1F] text-white"
                : "bg-[#F8F8FA] text-[#6E6E73] hover:bg-[#F0F0F2]"
            }`}
          >
            {t === "liquid-glass" ? "Clear iOS Glass" : t.charAt(0).toUpperCase() + t.slice(1)}
          </button>
        ))}
      </div>
    </div>
  );
}
