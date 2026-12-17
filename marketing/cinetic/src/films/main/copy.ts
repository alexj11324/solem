import { fonts } from '../../kit';
import type { NoticeData } from '../../kit';

export type Locale = 'en' | 'zh';

export const fontOf = (locale: Locale) =>
  locale === 'zh'
    ? 'Inter Variable, "PingFang SC", "Noto Sans CJK SC", "Hiragino Sans GB", "Microsoft YaHei", sans-serif'
    : fonts.inter;

export type ThemeMeta = {
  id: string;
  en: string;
  zh: string;
  light: boolean;
  free?: boolean;
  video?: string;
  still: string;
};

/** Exact 14 curated pure-Metal focus themes from Shared/ContentCatalog.swift (isFocusCurated). */
export const CURATED_THEMES: ThemeMeta[] = [
  { id: 'amberSun', en: 'Amber Sun', zh: '琥珀暖阳', light: true, video: 'themes/amberSun-phone.mp4', still: 'themes/amberSun.png' },
  { id: 'tidalDots', en: 'Tidal Dots', zh: '潮汐点阵', light: false, video: 'themes/tidalDots-phone.mp4', still: 'themes/tidalDots.png' },
  { id: 'nocturneGrain', en: 'Nocturne Grain', zh: '夜曲微粒', light: false, free: true, video: 'themes/nocturneGrain-phone.mp4', still: 'themes/nocturneGrain.png' },
  { id: 'curlInk', en: 'Curl Ink', zh: '墨韵流转', light: true, free: true, video: 'themes/curlInk-phone.mp4', still: 'themes/curlInk.png' },
  { id: 'eclipseMist', en: 'Eclipse Mist', zh: '蚀月轻雾', light: false, video: 'themes/eclipseMist-phone.mp4', still: 'themes/eclipseMist.png' },
  { id: 'architecturalGlass', en: 'Architectural Glass', zh: '建筑玻璃', light: false, video: 'themes/architecturalGlass-phone.mp4', still: 'themes/architecturalGlass.png' },
  { id: 'brushedTitanium', en: 'Brushed Titanium', zh: '拉丝钛金属', light: false, still: 'themes/brushedTitanium.png' },
  { id: 'dusk', en: 'Dusk', zh: '暮色', light: true, video: 'themes/dusk-phone.mp4', still: 'themes/dusk.png' },
  { id: 'solarHorizon', en: 'Solar Horizon', zh: '日出地平线', light: false, video: 'themes/solarHorizon-phone.mp4', still: 'themes/solarHorizon.png' },
  { id: 'silkRibbon', en: 'Silk Ribbon', zh: '丝带流光', light: false, still: 'themes/silkRibbon.png' },
  { id: 'zenRipple', en: 'Zen Ripple', zh: '禅意涟漪', light: false, still: 'themes/zenRipple.png' },
  { id: 'breatheHalo', en: 'Breathe Halo', zh: '呼吸光晕', light: false, still: 'themes/breatheHalo.png' },
  { id: 'warmPrism', en: 'Warm Prism', zh: '暖光棱镜', light: false, still: 'themes/warmPrism.png' },
  { id: 'auroraSilk', en: 'Aurora Silk', zh: '极光丝绸', light: false, video: 'themes/auroraSilk-phone.mp4', still: 'themes/auroraSilk.png' },
];

export const THEME_BY_ID: Record<string, ThemeMeta> = Object.fromEntries(CURATED_THEMES.map((t) => [t.id, t]));

export type SoundItem = {
  id: string;
  title: string;
  subtitle: string;
  cover: string;
};

export type CopyDeck = {
  notices: NoticeData[];
  beat3Line1: string;
  beat3Line2: string;
  chipBefore: string;
  chipAfter: string;
  beat5Line: string;
  beat6Line: string;
  freeLabel: string;
  beat7Line1: string;
  beat7Line2: string;
  unlimitedLabel: string;
  minutesSuffix: string;
  beat8Line1: string;
  beat8Line2: string;
  autoRepeatBadge: string;
  autoRepeatOn: string;
  beat9Line: string;
  soundTitle: string;
  tabs: { classical: string; nature: string; appleMusic: string };
  silentLabel: string;
  classicalItems: SoundItem[];
  natureItems: SoundItem[];
  appleMusicItems: SoundItem[];
  beat10Left: string;
  beat10Right: string;
  focusLabel: string;
  workLabel: string;
  studyLabel: string;
  readingLabel: string;
  clairPill: string;
  rainPill: string;
  beat11Line: string;
  focusingStatus: string;
  todayWidgetTitle: string;
  todayWidgetValue: string;
  streakWidgetTitle: string;
  streakWidgetValue: string;
  beat12Line: string;
  statsTitle: string;
  segments: [string, string, string, string];
  hrsUnit: string;
  minUnit: string;
  sessionsCountLabel: string;
  days: [string, string, string, string, string, string, string];
  tagWorkTime: string;
  tagStudyTime: string;
  tagReadingTime: string;
  peakHoursTitle: string;
  peakHoursCallout: string;
  peakHoursSub: string;
  icloudTitle: string;
  icloudSub: string;
  healthTitle: string;
  healthSub: string;
  syncedLabel: string;
  beat13ALine: string;
  achievementsTitle: string;
  upNextLabel: string;
  limitedEditionLabel: string;
  christmasTitle: string;
  christmasSub: string;
  sessionsSection: string;
  focusTimeSection: string;
  dailyStreakSection: string;
  medalNames: [string, string, string, string];
  beat13BLine1: string;
  beat13BLine2: string;
  shareHeader: string;
  shareTotal: string;
  shareSub: string;
  shareFooter: string;
  beat14Claim: string;
  pushLeft: string;
  pushRight: string;
  soundPunchLine1: string;
  soundPunchLine2: string;
  statsPunchLine: string;
  appStoreTop: string;
  appStoreBottom: string;
  urlText: string;
};

export const COPY: Record<Locale, CopyDeck> = {
  en: {
    notices: [
      { app: 'Messages', title: 'Quick question about the deck', body: 'Can you move slide 4 before 3pm?', time: 'now', icon: 'MessageCircle', colors: ['#34C759', '#1F9E43'] },
      { app: 'Calendar', title: 'Design sync in 10 min', body: 'Room 3B · Zoom link updated', time: '1m', icon: 'Calendar', colors: ['#FF3B30', '#C9251D'] },
      { app: 'Slack', title: '#product-launch · 14 unread', body: 'Maya: Did we finalize the build?', time: '2m', icon: 'Hash', colors: ['#4A154B', '#2E0A2F'] },
      { app: 'Mail', title: 'Re: Q4 roadmap review', body: 'Adding two more threads for today…', time: '3m', icon: 'Mail', colors: ['#007AFF', '#0055C4'] },
      { app: 'News', title: 'Breaking: Markets react to report', body: 'Live updates across global indexes', time: '4m', icon: 'Newspaper', colors: ['#FA2D48', '#C41630'] },
      { app: 'Slack', title: 'Alex mentioned you', body: '@here quick sanity check please', time: 'now', icon: 'Bell', colors: ['#E88B2E', '#B85D14'] },
    ],
    beat3Line1: 'A quieter space',
    beat3Line2: 'to focus',
    chipBefore: '14 living',
    chipAfter: 'themes',
    beat5Line: 'Swipe to shift the mood',
    beat6Line: '14 pure Metal themes',
    freeLabel: 'Free',
    beat7Line1: 'Set your rhythm,',
    beat7Line2: 'or go unlimited',
    unlimitedLabel: 'Unlimited',
    minutesSuffix: 'min',
    beat8Line1: 'Tags and',
    beat8Line2: 'Auto-Repeat',
    autoRepeatBadge: 'Auto-Repeat',
    autoRepeatOn: '25m · 5m × 4',
    beat9Line: '15 offline soundscapes and Apple Music',
    soundTitle: 'Soundscapes',
    tabs: { classical: 'Classical', nature: 'Nature', appleMusic: 'Apple Music' },
    silentLabel: 'Silent',
    classicalItems: [
      { id: 'clair', title: 'Clair de Lune', subtitle: 'Claude Debussy · Piano', cover: 'covers/cover-pianoClair.jpg' },
      { id: 'satie', title: 'Gymnopédie No. 1', subtitle: 'Erik Satie · Piano', cover: 'covers/cover-pianoSatie.jpg' },
      { id: 'nocturne', title: 'Velvet Nocturne', subtitle: 'Chopin · Evening Piano', cover: 'covers/cover-pianoNocturne.jpg' },
      { id: 'reverie', title: 'Rêverie', subtitle: 'Debussy · Quiet Keys', cover: 'covers/cover-pianoReverie.jpg' },
    ],
    natureItems: [
      { id: 'rain', title: 'Light Rain', subtitle: 'Soft steady rainfall', cover: 'covers/cover-lightRain.jpg' },
      { id: 'window', title: 'Rain on Glass', subtitle: 'Cozy indoor rain', cover: 'covers/cover-rainWindow.jpg' },
      { id: 'ocean', title: 'Ocean Waves', subtitle: 'Slow coastal tide', cover: 'covers/cover-oceanWaves.jpg' },
      { id: 'river', title: 'River Stream', subtitle: 'Gentle forest brook', cover: 'covers/cover-riverStream.jpg' },
    ],
    appleMusicItems: [
      { id: 'pure', title: 'Pure Focus', subtitle: 'Apple Music · Curated', cover: 'covers/cover-quietLibrary.jpg' },
      { id: 'piano', title: 'Piano Chill', subtitle: 'Apple Music · Instrumental', cover: 'covers/cover-pianoChopin16.jpg' },
      { id: 'ambient', title: 'Ambient Essentials', subtitle: 'Apple Music · Deep Work', cover: 'covers/cover-windTrees.jpg' },
      { id: 'guitar', title: 'Acoustic Satie', subtitle: 'Apple Music · Classical Guitar', cover: 'covers/cover-acousticSatie.jpg' },
    ],
    beat10Left: 'Tap play.',
    beat10Right: 'Noise disappears.',
    focusLabel: 'Focus',
    workLabel: 'Work',
    studyLabel: 'Study',
    readingLabel: 'Reading',
    clairPill: 'Clair de Lune',
    rainPill: 'Light Rain',
    beat11Line: 'Always in view, never in the way',
    focusingStatus: 'Work · Focusing',
    todayWidgetTitle: 'Today',
    todayWidgetValue: '1 hr 40 min',
    streakWidgetTitle: 'Daily streak',
    streakWidgetValue: '7 days',
    beat12Line: 'See when you focus best',
    statsTitle: 'Stats',
    segments: ['Day', 'Week', 'Month', 'Year'],
    hrsUnit: 'hrs,',
    minUnit: 'min',
    sessionsCountLabel: '10 focus sessions',
    days: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    tagWorkTime: '2h 15m',
    tagStudyTime: '1h 12m',
    tagReadingTime: '45m',
    peakHoursTitle: 'Peak focus hours',
    peakHoursCallout: 'Most focused · 10 AM',
    peakHoursSub: '9 AM – 11 AM this week',
    icloudTitle: 'iCloud Sync',
    icloudSub: 'Private across your Apple devices',
    healthTitle: 'Apple Health',
    healthSub: 'Saved as Mindful Minutes',
    syncedLabel: 'Active',
    beat13ALine: '13 sculpted 3D awards',
    achievementsTitle: 'Achievements',
    upNextLabel: 'Up Next',
    limitedEditionLabel: 'Limited Edition',
    christmasTitle: 'Christmas 2026',
    christmasSub: 'Focus on Christmas Day',
    sessionsSection: 'Sessions',
    focusTimeSection: 'Focus time',
    dailyStreakSection: 'Daily streak',
    medalNames: ['First Focus', '10 Sessions', '25 Hours', 'Christmas 2026'],
    beat13BLine1: 'Every session,',
    beat13BLine2: 'kept and shared',
    shareHeader: 'Solem · This Week',
    shareTotal: '4 hr 12 min',
    shareSub: '10 focus sessions',
    shareFooter: 'Made with Solem',
    beat14Claim: 'Make time for focus.',
    pushLeft: 'Clear',
    pushRight: 'the noise.',
    soundPunchLine1: '15 soundscapes.',
    soundPunchLine2: 'Offline & Apple Music.',
    statsPunchLine: 'See when you focus best.',
    appStoreTop: 'Available on the',
    appStoreBottom: 'App Store',
    urlText: 'getsolem.com',
  },
  zh: {
    notices: [
      { app: '信息', title: '方案第 4 页能提前发一下吗？', body: '下午三点前想先过一遍', time: '现在', icon: 'MessageCircle', colors: ['#34C759', '#1F9E43'] },
      { app: '日历', title: '设计评审 · 10 分钟后', body: '3B 会议室 · 会议链接已更新', time: '1分钟前', icon: 'Calendar', colors: ['#FF3B30', '#C9251D'] },
      { app: '群聊', title: '#产品发布 · 14 条未读', body: '林夕：新版本构建确认好了吗？', time: '2分钟前', icon: 'Hash', colors: ['#4A154B', '#2E0A2F'] },
      { app: '邮件', title: '回复：季度路线图复盘', body: '今天再补充两个待办事项…', time: '3分钟前', icon: 'Mail', colors: ['#007AFF', '#0055C4'] },
      { app: '资讯', title: '快讯：全球市场午后波动', body: '点击查看实时行情与解读', time: '4分钟前', icon: 'Newspaper', colors: ['#FA2D48', '#C41630'] },
      { app: '提醒', title: '有人 @ 了你', body: '@所有人 麻烦先看一下这个改动', time: '现在', icon: 'Bell', colors: ['#E88B2E', '#B85D14'] },
    ],
    beat3Line1: '给专注一片',
    beat3Line2: '静谧空间',
    chipBefore: '14 款实时',
    chipAfter: '动态主题',
    beat5Line: '左右轻滑，切换心境',
    beat6Line: '14 款纯 Metal 实时主题',
    freeLabel: '免费',
    beat7Line1: '滑动设定时长',
    beat7Line2: '或开启无限专注',
    unlimitedLabel: '无限专注',
    minutesSuffix: '分钟',
    beat8Line1: '专注标签与',
    beat8Line2: '自动循环',
    autoRepeatBadge: '自动循环',
    autoRepeatOn: '25分 · 5分 × 4',
    beat9Line: '15 款离线声景与 Apple Music',
    soundTitle: '专注声景',
    tabs: { classical: '古典音乐', nature: '自然', appleMusic: 'Apple Music' },
    silentLabel: '静音',
    classicalItems: [
      { id: 'clair', title: 'Clair de Lune', subtitle: 'Claude Debussy · Solo Piano', cover: 'covers/cover-pianoClair.jpg' },
      { id: 'satie', title: 'Still Piano', subtitle: 'Erik Satie · Gymnopédie No. 3', cover: 'covers/cover-pianoSatie.jpg' },
      { id: 'nocturne', title: 'Velvet Nocturne', subtitle: 'Frédéric Chopin · Op. 55 No. 2', cover: 'covers/cover-pianoChopin16.jpg' },
      { id: 'reverie', title: 'Rêverie', subtitle: 'Claude Debussy · Solo Piano', cover: 'covers/cover-pianoReverie.jpg' },
    ],
    natureItems: [
      { id: 'rain', title: '细雨轻落', subtitle: '轻柔绵密的雨声', cover: 'covers/cover-lightRain.jpg' },
      { id: 'window', title: '雨打窗棂', subtitle: '室内听雨的宁静', cover: 'covers/cover-rainWindow.jpg' },
      { id: 'ocean', title: '海浪潮汐', subtitle: '舒缓绵长的海岸潮声', cover: 'covers/cover-oceanWaves.jpg' },
      { id: 'river', title: '山间溪流', subtitle: '清澈轻柔的林间水流', cover: 'covers/cover-riverStream.jpg' },
    ],
    appleMusicItems: [
      { id: 'pure', title: 'Pure Focus', subtitle: 'Apple Music · 精选歌单', cover: 'covers/cover-quietLibrary.jpg' },
      { id: 'piano', title: 'Piano Chill', subtitle: 'Apple Music · 纯音乐', cover: 'covers/cover-pianoChopin16.jpg' },
      { id: 'ambient', title: 'Ambient Essentials', subtitle: 'Apple Music · 深度工作', cover: 'covers/cover-windTrees.jpg' },
      { id: 'guitar', title: 'Acoustic Gymnopédie', subtitle: 'Erik Satie · Classical Guitar', cover: 'covers/cover-acousticSatie.jpg' },
    ],
    beat10Left: '轻点开始',
    beat10Right: '繁杂尽数隐退',
    focusLabel: '专注',
    workLabel: '工作',
    studyLabel: '学习',
    readingLabel: '阅读',
    clairPill: 'Clair de Lune',
    rainPill: '细雨轻落',
    beat11Line: '锁屏灵动岛，抬眼可见',
    focusingStatus: '工作 · 专注中',
    todayWidgetTitle: '今日专注',
    todayWidgetValue: '1 小时 40 分',
    streakWidgetTitle: '连续专注',
    streakWidgetValue: '7 天',
    beat12Line: '看见你的高效专注时段',
    statsTitle: '专注统计',
    segments: ['日', '周', '月', '年'],
    hrsUnit: '小时',
    minUnit: '分钟',
    sessionsCountLabel: '10 次专注',
    days: ['一', '二', '三', '四', '五', '六', '日'],
    tagWorkTime: '2小时 15分',
    tagStudyTime: '1小时 12分',
    tagReadingTime: '45分钟',
    peakHoursTitle: '高效专注时段',
    peakHoursCallout: '最专注 · 上午 10:00',
    peakHoursSub: '本周 9:00 – 11:00 效率最高',
    icloudTitle: 'iCloud 同步',
    icloudSub: '私有同步至你的每台 Apple 设备',
    healthTitle: 'Apple 健康',
    healthSub: '自动写入正念分钟数',
    syncedLabel: '已开启',
    beat13ALine: '13 枚立体雕塑成就奖章',
    achievementsTitle: '成就',
    upNextLabel: '下一个目标',
    limitedEditionLabel: '限定奖章',
    christmasTitle: '2026 圣诞节',
    christmasSub: '在圣诞节留出专注时光',
    sessionsSection: '专注次数',
    focusTimeSection: '专注时长',
    dailyStreakSection: '连续专注',
    medalNames: ['首次专注', '10 次专注', '累计 25 小时', '2026 圣诞节'],
    beat13BLine1: '每一次专注',
    beat13BLine2: '都值得珍藏分享',
    shareHeader: 'Solem · 本周专注',
    shareTotal: '4 小时 12 分钟',
    shareSub: '10 次专注',
    shareFooter: 'Solem 专注记录',
    beat14Claim: '把时间，留给专注。',
    pushLeft: '告别',
    pushRight: '喧嚣。',
    soundPunchLine1: '15 款原生声景',
    soundPunchLine2: '离线播放与 Apple Music',
    statsPunchLine: '看见你的高效专注时段。',
    appStoreTop: 'App Store 现已上线',
    appStoreBottom: 'App Store',
    urlText: 'getsolem.com',
  },
};
