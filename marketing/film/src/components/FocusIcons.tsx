import React from "react";

interface IconProps {
  size?: number;
  color?: string;
  strokeWidth?: number;
}

export const TagIcon: React.FC<IconProps> = ({
  size = 20,
  color = "currentColor",
  strokeWidth = 1.9,
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M20.59 13.41l-7.17 7.17a2 2 0 0 1-2.83 0L2 12V2h10l8.59 8.59a2 2 0 0 1 0 2.82z"
      stroke={color}
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
    />
    <circle cx="7.5" cy="7.5" r="1.4" fill={color} />
  </svg>
);

export const RepeatIcon: React.FC<IconProps> = ({
  size = 20,
  color = "currentColor",
  strokeWidth = 2,
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M17 2l4 4-4 4"
      stroke={color}
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
    />
    <path
      d="M3 11V9a4 4 0 0 1 4-4h14"
      stroke={color}
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
    />
    <path
      d="M7 22l-4-4 4-4"
      stroke={color}
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
    />
    <path
      d="M21 13v2a4 4 0 0 1-4 4H3"
      stroke={color}
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const SlidersIcon: React.FC<IconProps> = ({
  size = 20,
  color = "currentColor",
  strokeWidth = 1.9,
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <line x1="4" y1="6" x2="20" y2="6" stroke={color} strokeWidth={strokeWidth} strokeLinecap="round" />
    <circle cx="9" cy="6" r="2.2" fill={color} />
    <line x1="4" y1="12" x2="20" y2="12" stroke={color} strokeWidth={strokeWidth} strokeLinecap="round" />
    <circle cx="15" cy="12" r="2.2" fill={color} />
    <line x1="4" y1="18" x2="20" y2="18" stroke={color} strokeWidth={strokeWidth} strokeLinecap="round" />
    <circle cx="10" cy="18" r="2.2" fill={color} />
  </svg>
);

export const PlayTriangleIcon: React.FC<IconProps> = ({
  size = 22,
  color = "currentColor",
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M7.5 4.8c0-1.1 1.2-1.8 2.15-1.22l10.2 6.2c.92.56.92 1.88 0 2.44l-10.2 6.2c-.95.58-2.15-.12-2.15-1.22V4.8z"
      fill={color}
    />
  </svg>
);

export const PianoKeysIcon: React.FC<IconProps> = ({
  size = 18,
  color = "currentColor",
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <rect x="3" y="5" width="18" height="14" rx="2.5" stroke={color} strokeWidth="1.8" />
    <line x1="9" y1="5" x2="9" y2="19" stroke={color} strokeWidth="1.5" />
    <line x1="15" y1="5" x2="15" y2="19" stroke={color} strokeWidth="1.5" />
    <rect x="7.3" y="5" width="3.4" height="8" rx="0.8" fill={color} />
    <rect x="13.3" y="5" width="3.4" height="8" rx="0.8" fill={color} />
  </svg>
);

export const RainCloudIcon: React.FC<IconProps> = ({
  size = 18,
  color = "currentColor",
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M7 15h10a4 4 0 0 0 .8-7.92A5.5 5.5 0 0 0 7.1 8.5 3.25 3.25 0 0 0 7 15z"
      stroke={color}
      strokeWidth="1.8"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
    <line x1="8.5" y1="18.5" x2="7.5" y2="21" stroke={color} strokeWidth="1.8" strokeLinecap="round" />
    <line x1="12.5" y1="18.5" x2="11.5" y2="21" stroke={color} strokeWidth="1.8" strokeLinecap="round" />
    <line x1="16.5" y1="18.5" x2="15.5" y2="21" stroke={color} strokeWidth="1.8" strokeLinecap="round" />
  </svg>
);

export const MusicNoteIcon: React.FC<IconProps> = ({
  size = 18,
  color = "currentColor",
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M9 18V6.2l11-2.2V16"
      stroke={color}
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
    <circle cx="6.5" cy="18" r="2.6" fill={color} />
    <circle cx="17.5" cy="16" r="2.6" fill={color} />
  </svg>
);

export const CloudIcon: React.FC<IconProps> = ({
  size = 24,
  color = "currentColor",
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M6.8 18.5h10.8a4.4 4.4 0 0 0 .9-8.71A6 6 0 0 0 6.9 8.9 4.5 4.5 0 0 0 6.8 18.5z"
      fill={color}
    />
  </svg>
);

export const CheckIcon: React.FC<IconProps> = ({
  size = 20,
  color = "currentColor",
  strokeWidth = 2.4,
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M5 12.5l4.8 4.8L19 7.8"
      stroke={color}
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const XIcon: React.FC<IconProps> = ({
  size = 20,
  color = "currentColor",
  strokeWidth = 2.2,
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M6.5 6.5l11 11M17.5 6.5l-11 11"
      stroke={color}
      strokeWidth={strokeWidth}
      strokeLinecap="round"
    />
  </svg>
);

export const ChevronUpDownIcon: React.FC<IconProps> = ({
  size = 14,
  color = "currentColor",
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path
      d="M8 9l4-4 4 4M8 15l4 4 4-4"
      stroke={color}
      strokeWidth="2.2"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const SpeakerSlashIcon: React.FC<IconProps> = ({
  size = 16,
  color = "currentColor",
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none">
    <path d="M11 5L6 9H3v6h3l5 4V5z" stroke={color} strokeWidth="1.9" strokeLinejoin="round" />
    <path d="M22 9l-6 6M16 9l6 6" stroke={color} strokeWidth="1.9" strokeLinecap="round" />
  </svg>
);
