"use client";

import { useState, useCallback, useSyncExternalStore } from "react";
import { motion, AnimatePresence } from "framer-motion";
import Link from "next/link";
import { usePathname } from "next/navigation";
import Image from "next/image";
import { isSoundEnabled, toggleSound, playClickPop, initAudio } from "@/lib/sound";
import { AppleIcon } from "@/components/AppleIcon";
import { useDownloadModal, MACOS_DOWNLOAD_URL } from "@/lib/downloadModalContext";

const navItems = [
  { name: "Features", href: "/features" },
  { name: "How it works", href: "/how-it-works" },
  { name: "Changelog", href: "/changelog" },
  { name: "Docs", href: "/docs" },
  { name: "About", href: "/about" },
];

const SCROLL_THRESHOLD = 24;

function subscribeScroll(onStoreChange: () => void) {
  window.addEventListener("scroll", onStoreChange, { passive: true });
  window.addEventListener("resize", onStoreChange, { passive: true });
  return () => {
    window.removeEventListener("scroll", onStoreChange);
    window.removeEventListener("resize", onStoreChange);
  };
}

function getScrollSnapshot() {
  return window.scrollY > SCROLL_THRESHOLD;
}

function getServerScrollSnapshot() {
  return false;
}

function useIsScrolled() {
  return useSyncExternalStore(
    subscribeScroll,
    getScrollSnapshot,
    getServerScrollSnapshot
  );
}

function NotchEar({ side }: { side: "left" | "right" }) {
  const isLeft = side === "left";
  return (
    <svg
      className={`pointer-events-none absolute top-0 ${
        isLeft ? "-left-4 md:-left-5" : "-right-4 md:-right-5"
      } h-4 w-4 md:h-5 md:w-5`}
      viewBox="0 0 20 20"
      aria-hidden="true"
    >
      {isLeft ? (
        <path d="M20 0v20C8.954 20 0 11.046 0 0h20z" fill="#000000" />
      ) : (
        <path d="M0 0v20C11.046 20 20 11.046 20 0H0z" fill="#000000" />
      )}
    </svg>
  );
}

function ActivityBars({
  active,
  onClick,
  dark = false,
}: {
  active: boolean;
  onClick: () => void;
  dark?: boolean;
}) {
  return (
    <button
      onClick={onClick}
      className={`relative flex h-10 w-10 items-center justify-center rounded-full transition-colors ${
        dark ? "hover:bg-white/10" : "hover:bg-black/5"
      }`}
      aria-label={active ? "Mute sounds" : "Unmute sounds"}
      title={active ? "Sound on (click to mute)" : "Sound off (click to unmute)"}
    >
      <div className="activity-bars mr-0">
        {[0, 1, 2, 3].map((i) => (
          <motion.div
            key={i}
            className="activity-bar"
            style={{
              backgroundColor: dark
                ? active
                  ? "#E4E4E7"
                  : "#71717A"
                : active
                  ? "#1D1D1F"
                  : "#CCCCCC",
            }}
            animate={
              active
                ? {
                    scaleY: [1, 1.5, 0.8, 1.2, 1],
                    transition: {
                      duration: 0.6,
                      repeat: Infinity,
                      delay: i * 0.1,
                      ease: "easeInOut",
                    },
                  }
                : { scaleY: 0.3 }
            }
          />
        ))}
      </div>
      {!active && (
        <div className="pointer-events-none absolute inset-0 flex items-center justify-center">
          <div
            className={`h-0.5 w-6 rotate-45 rounded-full ${
              dark ? "bg-red-400/90" : "bg-red-400"
            }`}
          />
        </div>
      )}
    </button>
  );
}

function MenuIcon({ open }: { open: boolean }) {
  return (
    <svg className="h-5 w-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
      {open ? (
        <path
          strokeLinecap="round"
          strokeLinejoin="round"
          strokeWidth={1.5}
          d="M6 18L18 6M6 6l12 12"
        />
      ) : (
        <path
          strokeLinecap="round"
          strokeLinejoin="round"
          strokeWidth={1.5}
          d="M4 6h16M4 12h16M4 18h16"
        />
      )}
    </svg>
  );
}

export default function Header() {
  const isScrolled = useIsScrolled();
  const [isMobileMenuOpen, setIsMobileMenuOpen] = useState(false);
  const [soundActive, setSoundActive] = useState(() => {
    if (typeof window === "undefined") return true;
    initAudio();
    return isSoundEnabled();
  });
  const pathname = usePathname();
  const { triggerDownload } = useDownloadModal();

  const handleSoundToggle = useCallback(() => {
    playClickPop();
    const newState = toggleSound();
    setSoundActive(newState);
  }, []);

  const handleMacDownload = useCallback(() => {
    playClickPop();
    triggerDownload(MACOS_DOWNLOAD_URL);
    setIsMobileMenuOpen(false);
  }, [triggerDownload]);

  const toggleMobileMenu = useCallback(() => {
    playClickPop();
    setIsMobileMenuOpen((open) => !open);
  }, []);

  return (
    <header className="pointer-events-none fixed inset-x-0 top-0 z-50">
      <div
        className={`pointer-events-auto mx-auto transition-all duration-300 ease-out ${
          isScrolled
            ? "mt-0 w-fit max-w-[calc(100%-1.5rem)]"
            : "mt-3 w-[min(100%-1.5rem,1100px)] md:mt-4"
        }`}
      >
        <div
          className={`relative transition-all duration-300 ease-out ${
            isScrolled
              ? "rounded-b-[18px] border border-b border-white/[0.08] bg-black shadow-[0_10px_28px_rgba(0,0,0,0.35)] md:rounded-b-[22px]"
              : "rounded-full border border-black/5 bg-white/92 shadow-[0_8px_30px_rgba(0,0,0,0.08)] backdrop-blur-[20px] saturate-150"
          }`}
        >
          {isScrolled && (
            <>
              <NotchEar side="left" />
              <NotchEar side="right" />
            </>
          )}

          {/* Desktop bar */}
          <div
            className={`hidden items-center gap-5 px-4 transition-all duration-300 ease-out md:flex lg:gap-6 ${
              isScrolled ? "h-[52px] px-5 lg:px-6" : "h-14 px-4"
            }`}
          >
            <Link href="/" className="flex shrink-0 items-center gap-2.5">
              <Image
                src={
                  isScrolled
                    ? "/brand/notchi-app-icon-dark.png"
                    : "/brand/notchi-app-icon.png"
                }
                alt="Notchi"
                width={26}
                height={26}
                className={`rounded-[6px] transition-all duration-300 ease-out ${
                  isScrolled ? "h-[26px] w-[26px]" : "h-7 w-7 rounded-[7px]"
                }`}
                priority
              />
              {isScrolled && (
                <span
                  className="h-1.5 w-1.5 rounded-full bg-[#5AC8FA]/80 shadow-[0_0_6px_rgba(90,200,250,0.55)]"
                  aria-hidden="true"
                />
              )}
            </Link>

            <nav className="flex items-center gap-0.5">
              {navItems.map((item) => {
                const active = pathname === item.href;
                return (
                  <Link
                    key={item.name}
                    href={item.href}
                    className={
                      isScrolled
                        ? `rounded-full px-3 py-1.5 text-[13px] font-medium transition-colors ${
                            active
                              ? "bg-white/10 text-white"
                              : "text-zinc-300 hover:bg-white/10 hover:text-white"
                          }`
                        : `nav-link ${active ? "bg-black/5" : ""}`
                    }
                  >
                    {item.name}
                  </Link>
                );
              })}
            </nav>

            <div className="ml-auto flex shrink-0 items-center gap-2">
              <ActivityBars
                active={soundActive}
                onClick={handleSoundToggle}
                dark={isScrolled}
              />
              <button
                type="button"
                onClick={handleMacDownload}
                className={
                  isScrolled
                    ? "inline-flex items-center gap-2 rounded-full bg-white px-3.5 py-1.5 text-[13px] font-semibold text-[#1D1D1F] transition-colors hover:bg-zinc-100"
                    : "btn-black-pill"
                }
              >
                <AppleIcon className="h-3.5 w-3.5 shrink-0 md:h-4 md:w-4" />
                <span>Download Notchi</span>
                {!isScrolled && <span className="ml-0.5">→</span>}
              </button>
            </div>
          </div>

          {/* Mobile bar */}
          <div
            className={`flex items-center gap-2 px-3 transition-all duration-300 ease-out md:hidden ${
              isScrolled
                ? "h-11 w-[min(100vw-1.5rem,360px)]"
                : "h-14 w-full"
            }`}
          >
            <Link href="/" className="flex min-w-0 flex-1 items-center gap-2 overflow-hidden">
              <Image
                src={
                  isScrolled
                    ? "/brand/notchi-app-icon-dark.png"
                    : "/brand/notchi-app-icon.png"
                }
                alt="Notchi"
                width={22}
                height={22}
                className={`shrink-0 rounded-[5px] transition-all duration-300 ease-out ${
                  isScrolled ? "h-[22px] w-[22px]" : "h-7 w-7 rounded-[7px]"
                }`}
                priority
              />
              <span
                className={`truncate font-semibold tracking-tight transition-colors duration-300 ease-out ${
                  isScrolled
                    ? "text-[13px] text-white"
                    : "text-[15px] text-[#1D1D1F]"
                }`}
              >
                Notchi
              </span>
            </Link>

            <div className="flex shrink-0 items-center gap-1">
              {isScrolled && (
                <button
                  type="button"
                  onClick={handleMacDownload}
                  className="inline-flex items-center gap-1 rounded-full bg-[#0071E3] px-2.5 py-1 text-[12px] font-semibold text-white transition-colors hover:bg-[#0077ED]"
                >
                  <AppleIcon className="h-3 w-3 shrink-0" />
                  Download
                </button>
              )}
              <button
                type="button"
                className={`relative z-10 flex shrink-0 items-center justify-center rounded-full transition-colors ${
                  isScrolled
                    ? "h-8 w-8 text-white hover:bg-white/10"
                    : "h-10 w-10 text-[#1D1D1F] hover:bg-black/5"
                }`}
                onClick={toggleMobileMenu}
                aria-label="Toggle menu"
                aria-expanded={isMobileMenuOpen}
              >
                <MenuIcon open={isMobileMenuOpen} />
              </button>
            </div>
          </div>
        </div>

        {/* Mobile menu — light under pill, dark tucked under notch */}
        <AnimatePresence>
          {isMobileMenuOpen && (
            <motion.div
              className={`w-full overflow-hidden md:hidden ${
                isScrolled
                  ? "mt-2 rounded-2xl border border-white/10 bg-[#09090b]/96 shadow-[0_16px_40px_rgba(0,0,0,0.45)] backdrop-blur-xl"
                  : "mt-2 rounded-2xl border border-black/5 bg-white/95 shadow-lg backdrop-blur-xl"
              }`}
              initial={{ opacity: 0, y: -10, scale: 0.95 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              exit={{ opacity: 0, y: -10, scale: 0.95 }}
              transition={{ duration: 0.2 }}
            >
              <nav className="flex flex-col gap-1 p-4">
                {navItems.map((item) => (
                  <Link
                    key={item.name}
                    href={item.href}
                    className={`rounded-xl px-4 py-3 text-sm font-medium transition-colors ${
                      isScrolled
                        ? pathname === item.href
                          ? "bg-white/10 text-white"
                          : "text-zinc-300 hover:bg-white/10 hover:text-white"
                        : pathname === item.href
                          ? "bg-black/5 text-[#1D1D1F]"
                          : "text-[#6E6E73] hover:bg-black/5 hover:text-[#1D1D1F]"
                    }`}
                    onClick={() => setIsMobileMenuOpen(false)}
                  >
                    {item.name}
                  </Link>
                ))}
                <div
                  className={`mt-2 flex items-center justify-between border-t px-4 py-3 pt-4 ${
                    isScrolled ? "border-white/10" : "border-black/5"
                  }`}
                >
                  <span
                    className={`text-sm ${
                      isScrolled ? "text-zinc-400" : "text-[#6E6E73]"
                    }`}
                  >
                    Sound effects
                  </span>
                  <ActivityBars
                    active={soundActive}
                    onClick={handleSoundToggle}
                    dark={isScrolled}
                  />
                </div>
                <button
                  type="button"
                  className={`mt-3 flex w-full items-center justify-center gap-2 text-center ${
                    isScrolled
                      ? "rounded-full bg-white px-4 py-3 text-sm font-semibold text-[#1D1D1F]"
                      : "btn-blue"
                  }`}
                  onClick={handleMacDownload}
                >
                  <AppleIcon className="h-4 w-4 shrink-0" />
                  Download Notchi
                </button>
              </nav>
            </motion.div>
          )}
        </AnimatePresence>
      </div>
    </header>
  );
}
