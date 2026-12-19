"use client";

import {
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
  type MouseEvent as ReactMouseEvent,
  type PointerEvent as ReactPointerEvent,
} from "react";
import Image from "next/image";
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
type FeatureTab = "media" | "timers" | "portal" | "status";

const notchSpring = { type: "spring" as const, stiffness: 420, damping: 34 };
const EAR_PATH_LEFT = "M0 0C11.046 0 20 8.954 20 20V0H0Z";
const EAR_PATH_RIGHT = "M20 0C8.954 0 0 8.954 0 20V0H20Z";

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
  { name: "Safari", gradient: "from-[#34C759] to-[#007AFF]", glyph: "􀎭" },
  { name: "Spotify", gradient: "from-[#1DB954] to-[#191414]", glyph: "♪" },
  { name: "Cursor", gradient: "from-[#1D1D1F] to-[#3F3F46]", glyph: "▣" },
  { name: "Messages", gradient: "from-[#34C759] to-[#30D158]", glyph: "💬" },
  { name: "Photos", gradient: "from-[#FFCC00] via-[#FF2D55] to-[#AF52DE]", glyph: "◇" },
] as const;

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

function NotchEar({
  side,
  fill,
}: {
  side: "left" | "right";
  fill: string;
}) {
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
      <svg className="hidden h-3.5 w-3.5 sm:block" viewBox="0 0 24 24" fill="none" aria-hidden>
        <rect x="4" y="4" width="7" height="7" rx="1.5" fill={stroke} opacity="0.9" />
        <rect x="13" y="4" width="7" height="7" rx="1.5" fill={stroke} opacity="0.55" />
        <rect x="4" y="13" width="7" height="7" rx="1.5" fill={stroke} opacity="0.7" />
        <rect x="13" y="13" width="7" height="7" rx="1.5" fill={stroke} opacity="0.4" />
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
        <span className="text-[10px] font-medium tabular-nums sm:text-[11px]">87%</span>
      </div>
    </div>
  );
}

export default function NotchDemo() {
  const [isExpanded, setIsExpanded] = useState(true);
  const [theme, setTheme] = useState<Theme>("dark");
  const [activeTab, setActiveTab] = useState<FeatureTab>("media");
  const [activeApp, setActiveApp] = useState("Safari");
  const [trackIndex, setTrackIndex] = useState(0);
  const [isPlaying, setIsPlaying] = useState(true);
  const [progress, setProgress] = useState(0.38);
  const [focusOn, setFocusOn] = useState(false);
  const [timerSeconds, setTimerSeconds] = useState(0);
  const [timerRunning, setTimerRunning] = useState(false);
  const [portalToast, setPortalToast] = useState(false);
  const [portalBusy, setPortalBusy] = useState(false);
  const [clock, setClock] = useState("Mon 9:41 AM");
  const scrubRef = useRef<HTMLDivElement>(null);
  const toastTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const track = TRACKS[trackIndex];
  const isLight = theme === "light";
  const isGlass = theme === "liquid-glass";

  const notchFill = isLight
    ? "rgba(255,255,255,0.88)"
    : isGlass
      ? "rgba(0,0,0,0.70)"
      : "#000000";

  const notchClass = isLight
    ? "bg-white/88 backdrop-blur-2xl text-[#1D1D1F] shadow-[inset_0_1px_0_rgba(255,255,255,0.65)]"
    : isGlass
      ? "bg-black/70 backdrop-blur-2xl text-white shadow-[inset_0_1px_0_rgba(255,255,255,0.18)]"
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
        base: "linear-gradient(150deg, #6EC8E8 0%, #8BB8F0 25%, #B8A8F0 55%, #E8C4F0 78%, #F0D8E8 100%)",
        layers: [
          "radial-gradient(ellipse 60% 50% at 20% 30%, rgba(255,255,255,0.45), transparent 55%)",
          "radial-gradient(ellipse 50% 40% at 75% 25%, rgba(120,220,255,0.4), transparent 50%)",
          "radial-gradient(ellipse 70% 45% at 55% 85%, rgba(180,140,255,0.35), transparent 55%)",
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
        "radial-gradient(ellipse 40% 30% at 60% 40%, rgba(60,200,255,0.12), transparent 50%)",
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
    if (!isPlaying || !isExpanded || activeTab !== "media") return;
    const id = setInterval(() => {
      setProgress((p) => (p >= 0.98 ? 0.02 : p + 0.004));
    }, 400);
    return () => clearInterval(id);
  }, [isPlaying, isExpanded, activeTab]);

  useEffect(() => {
    if (!timerRunning || timerSeconds <= 0) {
      if (timerSeconds <= 0 && timerRunning) setTimerRunning(false);
      return;
    }
    const id = setInterval(() => {
      setTimerSeconds((s) => Math.max(0, s - 1));
    }, 1000);
    return () => clearInterval(id);
  }, [timerRunning, timerSeconds]);

  useEffect(() => {
    return () => {
      if (toastTimer.current) clearTimeout(toastTimer.current);
    };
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

  const addTimer = (minutes: number, e: ReactMouseEvent) => {
    e.stopPropagation();
    playClickPop();
    setTimerSeconds((s) => s + minutes * 60);
    setTimerRunning(true);
    setActiveTab("timers");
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

  const desktopDim = isExpanded ? "opacity-55 blur-[1.5px] scale-[0.99]" : "opacity-100 blur-0";

  return (
    <div className="relative w-full max-w-full overflow-x-clip">
      {/* MacBook chassis */}
      <div className="relative rounded-t-[16px] bg-gradient-to-b from-[#3A3A3C] via-[#2C2C2E] to-[#1C1C1E] p-2 shadow-2xl sm:rounded-t-[20px] sm:p-3">
        {/* Camera housing lip */}
        <div className="pointer-events-none absolute left-1/2 top-1 z-30 h-1 w-10 -translate-x-1/2 rounded-full bg-black/40 sm:top-1.5" />

        {/* Screen */}
        <div className="relative aspect-[16/10] overflow-hidden rounded-t-[10px] sm:rounded-t-[12px]">
          {/* Wallpaper */}
          <div
            className="absolute inset-0"
            style={{ background: wallpaper.base }}
            onClick={() => setExpanded(false)}
          >
            {wallpaper.layers.map((layer, i) => (
              <div
                key={i}
                className="absolute inset-0"
                style={{ background: layer }}
              />
            ))}
            {/* Soft film grain */}
            <div
              className="absolute inset-0 opacity-[0.07] mix-blend-overlay"
              style={{
                backgroundImage:
                  "url(\"data:image/svg+xml,%3Csvg viewBox='0 0 200 200' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='4' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E\")",
              }}
            />
          </div>

          {/* Menu bar */}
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

          {/* Desktop window */}
          <div
            className={`absolute left-[6%] top-[18%] z-[5] w-[62%] max-w-[420px] overflow-hidden rounded-xl border shadow-[0_20px_50px_rgba(0,0,0,0.28)] backdrop-blur-2xl transition-all duration-500 sm:left-[10%] sm:top-[20%] sm:w-[55%] ${wallpaper.window} ${desktopDim}`}
            onClick={(e) => {
              e.stopPropagation();
              setExpanded(false);
            }}
          >
            <div
              className={`flex h-7 items-center gap-1.5 px-3 ${wallpaper.windowChrome}`}
            >
              <span className="h-2.5 w-2.5 rounded-full bg-[#FF5F57]" />
              <span className="h-2.5 w-2.5 rounded-full bg-[#FEBC2E]" />
              <span className="h-2.5 w-2.5 rounded-full bg-[#28C840]" />
              <span
                className={`ml-2 truncate text-[10px] ${
                  isLight ? "text-black/50" : "text-white/55"
                }`}
              >
                {activeApp === "Safari"
                  ? "notchi.app — Safari"
                  : activeApp === "Cursor"
                    ? "NotchiDemo.tsx — Cursor"
                    : `${activeApp}`}
              </span>
            </div>
            <div className="space-y-2 p-3 sm:p-4">
              <div
                className={`h-2 w-[40%] rounded-full ${
                  isLight ? "bg-black/10" : "bg-white/15"
                }`}
              />
              <div
                className={`h-2 w-[80%] rounded-full ${
                  isLight ? "bg-black/[0.07]" : "bg-white/10"
                }`}
              />
              <div
                className={`h-2 w-[60%] rounded-full ${
                  isLight ? "bg-black/[0.07]" : "bg-white/10"
                }`}
              />
              <div
                className={`mt-3 grid grid-cols-3 gap-2 ${
                  isLight ? "opacity-80" : "opacity-70"
                }`}
              >
                {[0, 1, 2].map((i) => (
                  <div
                    key={i}
                    className={`aspect-[4/3] rounded-lg ${
                      isLight
                        ? "bg-gradient-to-br from-sky-200/80 to-indigo-100/70"
                        : "bg-gradient-to-br from-white/15 to-white/5"
                    }`}
                  />
                ))}
              </div>
            </div>
          </div>

          {/* Dock */}
          <div
            className={`absolute bottom-2 left-1/2 z-[5] flex -translate-x-1/2 items-end gap-1 rounded-2xl border px-2 py-1.5 shadow-lg backdrop-blur-2xl transition-all duration-500 sm:bottom-3 sm:gap-1.5 sm:px-2.5 sm:py-2 ${wallpaper.dock} ${desktopDim}`}
            onClick={(e) => e.stopPropagation()}
          >
            {DOCK_APPS.map((app) => (
              <button
                key={app.name}
                type="button"
                title={app.name}
                onClick={() => {
                  playClickPop();
                  setActiveApp(app.name === "Finder" ? "Finder" : app.name);
                }}
                className={`flex h-7 w-7 items-center justify-center rounded-[9px] bg-gradient-to-br text-[11px] text-white shadow-sm transition-transform hover:-translate-y-1 sm:h-9 sm:w-9 sm:rounded-[11px] sm:text-sm ${app.gradient} ${
                  activeApp === app.name ? "ring-2 ring-white/70" : ""
                }`}
              >
                <span className="leading-none">{app.glyph === "􀎭" ? "🧭" : app.glyph}</span>
              </button>
            ))}
          </div>

          {/* Collapsed hint */}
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
                    isLight
                      ? "bg-white/75 text-[#1D1D1F]"
                      : "bg-black/45 text-white/90"
                  }`}
                >
                  Click notch to expand
                </div>
              </motion.div>
            )}
          </AnimatePresence>

          {/* Hardware-accurate notch */}
          <div className="absolute left-1/2 top-0 z-20 w-[min(94%,26rem)] -translate-x-1/2">
            <motion.div
              layout
              className={`relative mx-auto cursor-pointer overflow-visible ${notchClass}`}
              style={{
                borderTopLeftRadius: 0,
                borderTopRightRadius: 0,
                width: "100%",
              }}
              animate={{
                borderBottomLeftRadius: isExpanded ? 22 : 16,
                borderBottomRightRadius: isExpanded ? 22 : 16,
                height: isExpanded ? "auto" : 30,
                minHeight: isExpanded ? 168 : 30,
              }}
              transition={notchSpring}
              onClick={toggleExpanded}
            >
              <NotchEar side="left" fill={notchFill} />
              <NotchEar side="right" fill={notchFill} />

              {/* Camera lens */}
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
                      <div
                        className={`h-4 w-4 rounded-[4px] bg-gradient-to-br ${track.art}`}
                      />
                      <Waveform
                        playing={isPlaying}
                        colorClass={isLight ? "bg-[#1D1D1F]" : "bg-white"}
                        compact
                      />
                    </div>
                    <div className="w-4" />
                    <div className={`flex items-center gap-1.5 text-[10px] ${secondaryText}`}>
                      {timerSeconds > 0 ? (
                        <span className="tabular-nums font-medium text-amber-300">
                          {formatMmSs(timerSeconds)}
                        </span>
                      ) : (
                        <span className="tabular-nums font-medium">87%</span>
                      )}
                    </div>
                  </motion.div>
                ) : (
                  <motion.div
                    key="expanded"
                    className="relative px-2.5 pb-2.5 pt-3 sm:px-3 sm:pb-3 sm:pt-3.5"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                    transition={{ duration: 0.18 }}
                    onClick={(e) => e.stopPropagation()}
                  >
                    {/* Header / tabs */}
                    <div className="mb-2 flex items-center gap-1.5 sm:mb-2.5 sm:gap-2">
                      <div className="flex min-w-0 items-center gap-1.5">
                        <Image
                          src={
                            isLight
                              ? "/brand/notchi-app-icon.png"
                              : "/brand/notchi-app-icon-dark.png"
                          }
                          alt="Notchi"
                          width={18}
                          height={18}
                          className="h-[18px] w-[18px] rounded-[4px]"
                        />
                        <span className="hidden text-[11px] font-semibold sm:inline">
                          Notchi
                        </span>
                        <span className="h-1.5 w-1.5 rounded-full bg-emerald-400 shadow-[0_0_6px_rgba(52,211,153,0.8)]" />
                        <span className={`text-[10px] tabular-nums ${secondaryText}`}>
                          87%
                        </span>
                      </div>

                      <div className="ml-auto flex max-w-full items-center gap-0.5 overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
                        {(
                          [
                            ["media", "Media"],
                            ["timers", "Timers"],
                            ["portal", "Portal"],
                            ["status", "Status"],
                          ] as const
                        ).map(([id, label]) => (
                          <button
                            key={id}
                            type="button"
                            onClick={(e) => handleTab(id, e)}
                            className={`rounded-full px-2 py-0.5 text-[9px] font-medium transition-colors sm:px-2.5 sm:text-[10px] ${
                              activeTab === id
                                ? isLight
                                  ? "bg-[#1D1D1F] text-white"
                                  : "bg-white text-[#1D1D1F]"
                                : mutedChip
                            }`}
                          >
                            {label}
                          </button>
                        ))}
                        <button
                          type="button"
                          aria-label="Collapse notch"
                          onClick={toggleExpanded}
                          className={`ml-0.5 flex h-5 w-5 items-center justify-center rounded-full ${mutedChip}`}
                        >
                          <svg
                            className="h-3 w-3"
                            viewBox="0 0 12 12"
                            fill="none"
                            stroke="currentColor"
                            strokeWidth="1.6"
                          >
                            <path d="M3 7.5L6 4.5L9 7.5" strokeLinecap="round" />
                          </svg>
                        </button>
                      </div>
                    </div>

                    <AnimatePresence mode="wait">
                      {activeTab === "media" && (
                        <motion.div
                          key="media"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          transition={{ duration: 0.15 }}
                          className="space-y-2"
                        >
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
                                  <p
                                    className={`truncate text-[10px] sm:text-[11px] ${secondaryText}`}
                                  >
                                    {track.artist}
                                  </p>
                                </div>
                                <Waveform
                                  playing={isPlaying}
                                  colorClass={
                                    isLight ? "bg-[#1D1D1F]" : "bg-white"
                                  }
                                />
                              </div>

                              <div
                                ref={scrubRef}
                                className={`mt-2 h-1.5 cursor-pointer rounded-full ${
                                  isLight ? "bg-black/10" : "bg-white/15"
                                }`}
                                onPointerDown={handleScrubPointer}
                              >
                                <div
                                  className="relative h-full rounded-full bg-gradient-to-r from-rose-400 to-violet-500"
                                  style={{ width: `${progress * 100}%` }}
                                >
                                  <span className="absolute -right-1.5 top-1/2 h-3 w-3 -translate-y-1/2 rounded-full bg-white shadow" />
                                </div>
                              </div>
                              <div
                                className={`mt-1 flex justify-between text-[9px] tabular-nums ${secondaryText}`}
                              >
                                <span>
                                  {formatMmSs(progress * track.duration)}
                                </span>
                                <span>{formatMmSs(track.duration)}</span>
                              </div>
                            </div>
                          </div>

                          <div className="flex items-center justify-center gap-5">
                            <button
                              type="button"
                              className={`${secondaryText} transition-opacity hover:opacity-100`}
                              onClick={handlePrev}
                              aria-label="Previous track"
                            >
                              <svg className="h-4 w-4" fill="currentColor" viewBox="0 0 24 24">
                                <path d="M6 6h2v12H6zm3.5 6l8.5 6V6z" />
                              </svg>
                            </button>
                            <button
                              type="button"
                              className={`flex h-9 w-9 items-center justify-center rounded-full ${
                                isLight
                                  ? "bg-[#1D1D1F] text-white"
                                  : "bg-white text-[#1D1D1F]"
                              }`}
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
                            <button
                              type="button"
                              className={`${secondaryText} transition-opacity hover:opacity-100`}
                              onClick={handleNext}
                              aria-label="Next track"
                            >
                              <svg className="h-4 w-4" fill="currentColor" viewBox="0 0 24 24">
                                <path d="M6 18l8.5-6L6 6v12zM16 6v12h2V6h-2z" />
                              </svg>
                            </button>
                          </div>

                          <div className="flex flex-wrap items-center gap-1.5 pt-0.5">
                            <span
                              className={`rounded-full px-2 py-0.5 text-[9px] font-medium sm:text-[10px] ${mutedChip}`}
                            >
                              24° Clear · Open-Meteo
                            </span>
                            <button
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                playClickPop();
                                setFocusOn((v) => !v);
                              }}
                              className={`rounded-full px-2 py-0.5 text-[9px] font-medium sm:text-[10px] ${
                                focusOn
                                  ? "bg-violet-500/90 text-white"
                                  : mutedChip
                              }`}
                            >
                              {focusOn ? "Do Not Disturb" : "Focus"}
                            </button>
                            <span
                              className={`rounded-full px-2 py-0.5 text-[9px] font-medium sm:text-[10px] ${mutedChip}`}
                            >
                              AirPods Pro 94%
                            </span>
                          </div>
                        </motion.div>
                      )}

                      {activeTab === "timers" && (
                        <motion.div
                          key="timers"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          className="space-y-3 py-1"
                        >
                          <div className="text-center">
                            <p
                              className={`text-[28px] font-light tabular-nums tracking-tight sm:text-[32px] ${
                                timerSeconds > 0 && timerSeconds < 60
                                  ? "text-amber-300"
                                  : ""
                              }`}
                            >
                              {formatMmSs(timerSeconds)}
                            </p>
                            <p className={`text-[10px] ${secondaryText}`}>
                              {timerRunning
                                ? "Counting down"
                                : timerSeconds > 0
                                  ? "Paused"
                                  : "Quick start a timer"}
                            </p>
                          </div>
                          <div className="flex flex-wrap items-center justify-center gap-1.5">
                            {[1, 5, 15].map((m) => (
                              <button
                                key={m}
                                type="button"
                                onClick={(e) => addTimer(m, e)}
                                className={`rounded-full px-3 py-1 text-[11px] font-semibold ${
                                  isLight
                                    ? "bg-[#1D1D1F] text-white"
                                    : "bg-white text-[#1D1D1F]"
                                }`}
                              >
                                +{m}m
                              </button>
                            ))}
                            <button
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                playClickPop();
                                if (timerSeconds > 0) setTimerRunning((r) => !r);
                              }}
                              className={`rounded-full px-3 py-1 text-[11px] font-medium ${mutedChip}`}
                            >
                              {timerRunning ? "Pause" : "Resume"}
                            </button>
                            <button
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                playClickPop();
                                setTimerSeconds(0);
                                setTimerRunning(false);
                              }}
                              className={`rounded-full px-3 py-1 text-[11px] font-medium ${mutedChip}`}
                            >
                              Reset
                            </button>
                          </div>
                        </motion.div>
                      )}

                      {activeTab === "portal" && (
                        <motion.div
                          key="portal"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          className="space-y-2.5 py-1"
                        >
                          <div className="flex items-center gap-2">
                            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-gradient-to-br from-[#1D1D1F] to-[#3A3A3C] text-white shadow">
                              <span className="text-sm">📱</span>
                            </div>
                            <div className="min-w-0">
                              <p className="text-[12px] font-semibold">
                                iPhone 17 Pro · Connected
                              </p>
                              <p className={`text-[10px] ${secondaryText}`}>
                                Notchi Portal · Local drop
                              </p>
                            </div>
                          </div>
                          <button
                            type="button"
                            onClick={sendPortalFile}
                            className={`flex w-full items-center justify-center gap-2 rounded-xl border border-dashed px-3 py-3 text-[11px] font-medium transition-colors ${
                              isLight
                                ? "border-black/15 bg-black/[0.03] hover:bg-black/[0.06]"
                                : "border-white/20 bg-white/5 hover:bg-white/10"
                            }`}
                          >
                            {portalBusy ? "Sending…" : "Drop files or click Send Photo"}
                          </button>
                          <AnimatePresence>
                            {portalToast && (
                              <motion.div
                                initial={{ opacity: 0, y: 6, scale: 0.96 }}
                                animate={{ opacity: 1, y: 0, scale: 1 }}
                                exit={{ opacity: 0, y: 4 }}
                                className={`rounded-lg px-3 py-2 text-center text-[11px] font-medium ${
                                  isLight
                                    ? "bg-emerald-500/15 text-emerald-800"
                                    : "bg-emerald-400/20 text-emerald-100"
                                }`}
                              >
                                IMG_4821.HEIC received
                              </motion.div>
                            )}
                          </AnimatePresence>
                        </motion.div>
                      )}

                      {activeTab === "status" && (
                        <motion.div
                          key="status"
                          initial={{ opacity: 0, y: 4 }}
                          animate={{ opacity: 1, y: 0 }}
                          exit={{ opacity: 0, y: -4 }}
                          className="grid grid-cols-2 gap-1.5 py-0.5"
                        >
                          {[
                            { label: "Battery 87%", sub: "On Battery" },
                            { label: "Weather 24°", sub: "Sunny" },
                            {
                              label: focusOn ? "Do Not Disturb" : "Focus Off",
                              sub: "Click to toggle",
                              action: () => setFocusOn((v) => !v),
                            },
                            { label: "AirPods Pro 94%", sub: "Connected" },
                            {
                              label: "Corner Gestures",
                              sub: "Active",
                              wide: true,
                            },
                          ].map((item) => (
                            <button
                              key={item.label}
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                playClickPop();
                                item.action?.();
                              }}
                              className={`rounded-xl px-2.5 py-2 text-left ${mutedChip} ${
                                "wide" in item && item.wide ? "col-span-2" : ""
                              }`}
                            >
                              <p className="text-[11px] font-semibold">{item.label}</p>
                              <p className={`text-[9px] ${secondaryText}`}>{item.sub}</p>
                            </button>
                          ))}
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

      {/* Bottom bezel + hinge */}
      <div className="relative h-3 rounded-b-md bg-gradient-to-b from-[#1C1C1E] to-[#0A0A0A] sm:h-4 sm:rounded-b-lg">
        <div className="absolute inset-x-[18%] top-0 h-px bg-white/10" />
      </div>
      <div className="mx-auto h-1.5 w-full rounded-b-xl bg-gradient-to-b from-[#2A2A2C] to-[#111] shadow-md" />

      {/* Theme switcher */}
      <div className="mt-6 flex flex-wrap justify-center gap-2">
        {(["dark", "liquid-glass", "light"] as Theme[]).map((t) => (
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
            {t === "liquid-glass"
              ? "Liquid Glass"
              : t.charAt(0).toUpperCase() + t.slice(1)}
          </button>
        ))}
      </div>
    </div>
  );
}
