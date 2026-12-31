import { FEATURED_THEMES, EXTRA_THEMES, PRO_PLANS, FAQ_ITEMS, type BillingCycle } from "./content";
import type { Locale } from "./locale";

const themeNames = ["夜曲微粒", "墨韻流轉", "琥珀暖陽", "日出地平線", "暮色", "禪意漣漪", "建築玻璃", "潮汐點陣", "極光絲綢", "暖光稜鏡", "蝕月輕霧", "絲帶流光", "呼吸光暈", "拉絲鈦金屬"];
const zhThemes = [...FEATURED_THEMES, ...EXTRA_THEMES].map((theme,index)=>({...theme,title:themeNames[index]}));
const zhPlans: typeof PRO_PLANS = {
  yearly: {price:"US$17.99",cadence:"每年",badge:"符合資格可免費試用",desc:"使用全部 14 種動態主題、iOS 26+ 系統級鬧鐘提醒、專注統計、自訂標籤、自動循環、iCloud 同步與 Apple 健康。",perk:"啟用通知後，試用續訂前 48 小時在裝置上提醒"},
  monthly: {price:"US$2.99",cadence:"每月",badge:"按月續訂",desc:"透過 App Store 按月訂閱 Solem Pro。可在 Apple 帳號設定中取消續訂。",perk:"可在 Apple 帳號設定中取消續訂"},
  lifetime: {price:"US$19.99",cadence:"一次付款",badge:"無訂閱",desc:"一次付款取得 Solem Pro 功能與主題，不會自動續訂。",perk:"可使用 Apple 帳號回復購買項目"},
};
export const ZH_FAQ = [
  { id:"q1",question:"Solem 需要註冊帳號嗎？我的專注紀錄會上傳嗎？",answer:"不需要建立 Solem 帳號。專注紀錄、標籤和偏好保留在裝置上，不會上傳到我們的伺服器。有啟用 Pro 的私人 iCloud Drive 同步時，這些資料會儲存在自己的 iCloud。"},
  { id:"q2",question:"iCloud Drive 同步會同步正在進行的計時嗎？",answer:"Solem Pro 用戶啟用 Apple 帳號的 iCloud Drive 後，可以在 iPhone 與 iPad 之間同步已完成的專注紀錄、標籤和偏好設定。正在進行的計時仍留在開始計時的裝置。"},
  { id:"q3",question:"如何使用 Apple 健康正念分鐘數？",answer:"Solem Pro 用戶可在設定的 Apple 服務中啟用 Apple 健康，授權將已完成的專注時間寫入正念分鐘數，休息和暫停不計入。Solem 不會讀取健康資料。"},
  { id:"q4",question:"如果不續訂 Solem Pro，紀錄會不見嗎？",answer:"專注紀錄和標籤仍保留在原裝置。免費計時、完成提示音、通知、15 種內建聲景、Apple Music 播放、工作、學習、閱讀標籤和成就仍可使用。重新訂閱可恢復 Pro 功能。"},
  { id:"q5",question:"免費試用的續訂提醒如何運作？",answer:"符合資格的 App Store 免費試用開始後，若已開啟通知，Solem 會依照確認的試用結束日期，在續訂前 48 小時安排裝置上的本機通知。"},
  { id:"q6",question:"支援哪些裝置及系統功能？",answer:"支援 iPhone 和 iPad（iOS 17／iPadOS 17 或更新版本）的直向與橫向畫面、主畫面和鎖定畫面小工具、相容 iPhone 的動態島即時動態，以及動態字級、旁白、減少動態效果。iOS 26 支援 Liquid Glass 控制項。"},
  { id:"q7",question:"開啟靜音或專注模式還能收到計時提醒嗎？",answer:"一般完成提示音和本機通知免費，但會受到裝置設定影響。Solem Pro 用戶在 iOS 26 或更新版本授權並開啟系統級鬧鐘提醒後，可在靜音與專注模式中響鈴。"},
  { id:"q8",question:"沒有網路可以用番茄鐘和聲景嗎？",answer:"安裝後可以離線使用倒數、正計時與 15 種免費內建聲景。Apple Music 串流需要有效訂閱及網路；購買驗證、下載內容更新與 iCloud 同步也需要網路。"},
  { id:"q9",question:"免費版與 Solem Pro 有什麼不同？",answer:"免費版提供 5 至 180 分鐘倒數、∞ 正計時、兩種動態主題、15 種離線聲景、三種內建標籤、小工具與成就。Solem Pro 提供全部 14 種主題、自動循環、自訂標籤、專注統計、支援的系統級鬧鐘提醒、私人 iCloud Drive 同步與 Apple 健康功能，並有月繳、年繳或一次買斷方案。"},
];
const details = [
  { title:"iPhone 與 iPad 原生 App",body:"支援直向與橫向畫面，iOS 26 亦支援 Liquid Glass 控制項。" },
  { title:"私人 iCloud 同步",body:"Solem Pro 可透過私人 iCloud Drive 同步已完成的專注紀錄、標籤與設定；正在進行的計時仍留在原裝置。" },
  { title:"Apple 健康正念分鐘數",body:"Solem Pro 可經授權寫入完成的專注時數，不含休息與暫停；Solem 不讀取健康資料。" },
  { title:"休息與自動循環",body:"倒數後可安排休息。Solem Pro 可開啟自動循環，在專注與休息之間銜接。" },
  { title:"輔助使用",body:"計時、統計和成就支援動態字級、旁白和減少動態效果。" },
  { title:"提示音與提醒",body:"完成提示音、本機通知、每日專注提醒和符合資格的試用續訂前 48 小時提醒免費。iOS 26+ 的 Solem Pro 系統級鬧鐘提醒需啟用並授權。" },
];
export function localizedContent(locale: Locale) {
  const zh = locale === "zh-Hant";
  return {
    featured: zh ? zhThemes.slice(0,FEATURED_THEMES.length) : FEATURED_THEMES,
    extra: zh ? zhThemes.slice(FEATURED_THEMES.length) : EXTRA_THEMES,
    plans: zh ? zhPlans : PRO_PLANS as Record<BillingCycle, typeof PRO_PLANS[BillingCycle]>,
    faq: zh ? ZH_FAQ : FAQ_ITEMS,
    details,
    freePerks: ["5 至 180 分鐘倒數及不限時 ∞ 正計時","兩種免費動態主題：夜曲微粒、墨韻流轉","全部 15 種內建古典音樂和環境聲景","專注時播放 Apple Music 播放清單（需 Apple Music 訂閱）","工作、學習、閱讀標籤及全部 13 種成就","主畫面與鎖定畫面小工具、相容 iPhone 的動態島即時動態"],
  };
}
