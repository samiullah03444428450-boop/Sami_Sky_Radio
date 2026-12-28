-- Online Radio Player
local RADIO_VERSION = "1.6.0"
-- Keep the three-part updater counter for older installed versions.
local RELEASE_VERSION = "1.6"
local STATIONS_PER_PAGE = 100
local STATION_BATCH_SIZE = 50
require "import"
import "android.widget.*"
import "android.view.*"
import "android.net.Uri"
import "android.media.MediaPlayer"
import "java.util.Locale"
import "android.os.Handler"
import "android.os.Looper"
import "android.app.AlertDialog"
import "android.view.WindowManager"
import "java.lang.Runnable"
import "android.text.TextWatcher"
import "android.content.DialogInterface"
import "android.widget.AdapterView"
import "java.net.URLEncoder"
import "java.util.HashMap"
import "android.content.ClipData"
local cjson = require "cjson"
local prefs = this.getSharedPreferences("RadioAppPrefs", 0)
local editor = prefs.edit()
local api_servers = {
"https://de1.api.radio-browser.info/json",
"https://nl1.api.radio-browser.info/json",
"https://at1.api.radio-browser.info/json",
"https://all.api.radio-browser.info/json"
}
local active_api = ""
local station_list = {}
local favorites_list = {}
local history_list = {}
local manual_list = {}
local current_station_index = 1
local player = nil
local player_status_tv = nil
local player_timer_tv = nil
local btn_play_pause = nil
local is_init_done = false
local my_country_code = Locale.getDefault().getCountry()
local sleep_timer_seconds = 0
local sleepTimerHandler = Handler()
local sleepTimerRunnable = nil
local selected_country_code = "ALL"
local selected_country_name = "All"
local sort_options = {
{name = "Most played", param = "order=clickcount&reverse=true"},
{name = "Most voted", param = "order=votes&reverse=true"},
{name = "Trending", param = "order=clicktrend&reverse=true"},
{name = "Name A-Z", param = "order=name&reverse=false"},
{name = "Name Z-A", param = "order=name&reverse=true"},
{name = "Random", param = "order=random&reverse=false"}
}
local country_options = {
{name = "All", code = "ALL"},
{name = "Andorra", code = "AD"},
{name = "Các Tiểu vương quốc Ả Rập Thống nhất", code = "AE"},
{name = "Afghanistan", code = "AF"},
{name = "Antigua và Barbuda", code = "AG"},
{name = "Anguilla", code = "AI"},
{name = "Albania", code = "AL"},
{name = "Armenia", code = "AM"},
{name = "Angola", code = "AO"},
{name = "Nam Cực", code = "AQ"},
{name = "Argentina", code = "AR"},
{name = "Samoa thuộc Mỹ", code = "AS"},
{name = "Áo", code = "AT"},
{name = "Úc", code = "AU"},
{name = "Aruba", code = "AW"},
{name = "Quần đảo Åland", code = "AX"},
{name = "Azerbaijan", code = "AZ"},
{name = "Bosnia và Herzegovina", code = "BA"},
{name = "Barbados", code = "BB"},
{name = "Bangladesh", code = "BD"},
{name = "Bỉ", code = "BE"},
{name = "Burkina Faso", code = "BF"},
{name = "Bulgaria", code = "BG"},
{name = "Bahrain", code = "BH"},
{name = "Burundi", code = "BI"},
{name = "Benin", code = "BJ"},
{name = "Saint Barthélemy", code = "BL"},
{name = "Bermuda", code = "BM"},
{name = "Brunei", code = "BN"},
{name = "Bolivia", code = "BO"},
{name = "Caribe thuộc Hà Lan", code = "BQ"},
{name = "Brazil", code = "BR"},
{name = "Bahamas", code = "BS"},
{name = "Bhutan", code = "BT"},
{name = "Đảo Bouvet", code = "BV"},
{name = "Botswana", code = "BW"},
{name = "Belarus", code = "BY"},
{name = "Belize", code = "BZ"},
{name = "Canada", code = "CA"},
{name = "Quần đảo Cocos", code = "CC"},
{name = "Cộng hòa Dân chủ Congo", code = "CD"},
{name = "Cộng hòa Trung Phi", code = "CF"},
{name = "Congo", code = "CG"},
{name = "Thụy Sĩ", code = "CH"},
{name = "Bờ Biển Ngà", code = "CI"},
{name = "Quần đảo Cook", code = "CK"},
{name = "Chile", code = "CL"},
{name = "Cameroon", code = "CM"},
{name = "Trung Quốc", code = "CN"},
{name = "Colombia", code = "CO"},
{name = "Costa Rica", code = "CR"},
{name = "Cuba", code = "CU"},
{name = "Cape Verde", code = "CV"},
{name = "Curaçao", code = "CW"},
{name = "Đảo Giáng Sinh", code = "CX"},
{name = "Síp", code = "CY"},
{name = "Cộng hòa Séc", code = "CZ"},
{name = "Đức", code = "DE"},
{name = "Djibouti", code = "DJ"},
{name = "Đan Mạch", code = "DK"},
{name = "Dominica", code = "DM"},
{name = "Cộng hòa Dominica", code = "DO"},
{name = "Algeria", code = "DZ"},
{name = "Ecuador", code = "EC"},
{name = "Estonia", code = "EE"},
{name = "Ai Cập", code = "EG"},
{name = "Tây Sahara", code = "EH"},
{name = "Eritrea", code = "ER"},
{name = "Tây Ban Nha", code = "ES"},
{name = "Ethiopia", code = "ET"},
{name = "Phần Lan", code = "FI"},
{name = "Fiji", code = "FJ"},
{name = "Quần đảo Falkland", code = "FK"},
{name = "Micronesia", code = "FM"},
{name = "Quần đảo Faroe", code = "FO"},
{name = "Pháp", code = "FR"},
{name = "Gabon", code = "GA"},
{name = "Vương quốc Anh", code = "GB"},
{name = "Grenada", code = "GD"},
{name = "Gruzia", code = "GE"},
{name = "Guiana thuộc Pháp", code = "GF"},
{name = "Guernsey", code = "GG"},
{name = "Ghana", code = "GH"},
{name = "Gibraltar", code = "GI"},
{name = "Greenland", code = "GL"},
{name = "Gambia", code = "GM"},
{name = "Guinea", code = "GN"},
{name = "Guadeloupe", code = "GP"},
{name = "Guinea Xích Đạo", code = "GQ"},
{name = "Hy Lạp", code = "GR"},
{name = "Nam Georgia và Quần đảo Nam Sandwich", code = "GS"},
{name = "Guatemala", code = "GT"},
{name = "Guam", code = "GU"},
{name = "Guinea-Bissau", code = "GW"},
{name = "Guyana", code = "GY"},
{name = "Hồng Kông", code = "HK"},
{name = "Đảo Heard và Quần đảo McDonald", code = "HM"},
{name = "Honduras", code = "HN"},
{name = "Croatia", code = "HR"},
{name = "Haiti", code = "HT"},
{name = "Hungary", code = "HU"},
{name = "Indonesia", code = "ID"},
{name = "Ireland", code = "IE"},
{name = "Israel", code = "IL"},
{name = "Đảo Man", code = "IM"},
{name = "Ấn Độ", code = "IN"},
{name = "Lãnh thổ Ấn Độ Dương thuộc Anh", code = "IO"},
{name = "Iraq", code = "IQ"},
{name = "Iran", code = "IR"},
{name = "Iceland", code = "IS"},
{name = "Ý", code = "IT"},
{name = "Jersey", code = "JE"},
{name = "Jamaica", code = "JM"},
{name = "Jordan", code = "JO"},
{name = "Nhật Bản", code = "JP"},
{name = "Kenya", code = "KE"},
{name = "Kyrgyzstan", code = "KG"},
{name = "Campuchia", code = "KH"},
{name = "Kiribati", code = "KI"},
{name = "Comoros", code = "KM"},
{name = "Saint Kitts và Nevis", code = "KN"},
{name = "Triều Tiên", code = "KP"},
{name = "Hàn Quốc", code = "KR"},
{name = "Kuwait", code = "KW"},
{name = "Quần đảo Cayman", code = "KY"},
{name = "Kazakhstan", code = "KZ"},
{name = "Lào", code = "LA"},
{name = "Lebanon", code = "LB"},
{name = "Saint Lucia", code = "LC"},
{name = "Liechtenstein", code = "LI"},
{name = "Sri Lanka", code = "LK"},
{name = "Liberia", code = "LR"},
{name = "Lesotho", code = "LS"},
{name = "Litva", code = "LT"},
{name = "Luxembourg", code = "LU"},
{name = "Latvia", code = "LV"},
{name = "Libya", code = "LY"},
{name = "Maroc", code = "MA"},
{name = "Monaco", code = "MC"},
{name = "Moldova", code = "MD"},
{name = "Montenegro", code = "ME"},
{name = "Saint Martin", code = "MF"},
{name = "Madagascar", code = "MG"},
{name = "Quần đảo Marshall", code = "MH"},
{name = "Bắc Macedonia", code = "MK"},
{name = "Mali", code = "ML"},
{name = "Myanmar", code = "MM"},
{name = "Mông Cổ", code = "MN"},
{name = "Ma Cao", code = "MO"},
{name = "Quần đảo Bắc Mariana", code = "MP"},
{name = "Martinique", code = "MQ"},
{name = "Mauritania", code = "MR"},
{name = "Montserrat", code = "MS"},
{name = "Malta", code = "MT"},
{name = "Mauritius", code = "MU"},
{name = "Maldives", code = "MV"},
{name = "Malawi", code = "MW"},
{name = "Mexico", code = "MX"},
{name = "Malaysia", code = "MY"},
{name = "Mozambique", code = "MZ"},
{name = "Namibia", code = "NA"},
{name = "New Caledonia", code = "NC"},
{name = "Niger", code = "NE"},
{name = "Đảo Norfolk", code = "NF"},
{name = "Nigeria", code = "NG"},
{name = "Nicaragua", code = "NI"},
{name = "Hà Lan", code = "NL"},
{name = "Na Uy", code = "NO"},
{name = "Nepal", code = "NP"},
{name = "Nauru", code = "NR"},
{name = "Niue", code = "NU"},
{name = "New Zealand", code = "NZ"},
{name = "Oman", code = "OM"},
{name = "Panama", code = "PA"},
{name = "Peru", code = "PE"},
{name = "Polynesia thuộc Pháp", code = "PF"},
{name = "Papua New Guinea", code = "PG"},
{name = "Philippines", code = "PH"},
{name = "Pakistan", code = "PK"},
{name = "Ba Lan", code = "PL"},
{name = "Saint Pierre và Miquelon", code = "PM"},
{name = "Quần đảo Pitcairn", code = "PN"},
{name = "Puerto Rico", code = "PR"},
{name = "Palestine", code = "PS"},
{name = "Bồ Đào Nha", code = "PT"},
{name = "Palau", code = "PW"},
{name = "Paraguay", code = "PY"},
{name = "Qatar", code = "QA"},
{name = "Réunion", code = "RE"},
{name = "Romania", code = "RO"},
{name = "Serbia", code = "RS"},
{name = "Nga", code = "RU"},
{name = "Rwanda", code = "RW"},
{name = "Ả Rập Xê Út", code = "SA"},
{name = "Quần đảo Solomon", code = "SB"},
{name = "Seychelles", code = "SC"},
{name = "Sudan", code = "SD"},
{name = "Thụy Điển", code = "SE"},
{name = "Singapore", code = "SG"},
{name = "Saint Helena", code = "SH"},
{name = "Slovenia", code = "SI"},
{name = "Svalbard và Jan Mayen", code = "SJ"},
{name = "Slovakia", code = "SK"},
{name = "Sierra Leone", code = "SL"},
{name = "San Marino", code = "SM"},
{name = "Senegal", code = "SN"},
{name = "Somalia", code = "SO"},
{name = "Suriname", code = "SR"},
{name = "Nam Sudan", code = "SS"},
{name = "São Tomé và Príncipe", code = "ST"},
{name = "El Salvador", code = "SV"},
{name = "Sint Maarten", code = "SX"},
{name = "Syria", code = "SY"},
{name = "Eswatini", code = "SZ"},
{name = "Quần đảo Turks và Caicos", code = "TC"},
{name = "Chad", code = "TD"},
{name = "Vùng đất phía Nam thuộc Pháp", code = "TF"},
{name = "Togo", code = "TG"},
{name = "Thái Lan", code = "TH"},
{name = "Tajikistan", code = "TJ"},
{name = "Tokelau", code = "TK"},
{name = "Đông Timor", code = "TL"},
{name = "Turkmenistan", code = "TM"},
{name = "Tunisia", code = "TN"},
{name = "Tonga", code = "TO"},
{name = "Thổ Nhĩ Kỳ", code = "TR"},
{name = "Trinidad và Tobago", code = "TT"},
{name = "Tuvalu", code = "TV"},
{name = "Đài Loan", code = "TW"},
{name = "Tanzania", code = "TZ"},
{name = "Ukraine", code = "UA"},
{name = "Uganda", code = "UG"},
{name = "Các tiểu đảo xa của Hoa Kỳ", code = "UM"},
{name = "Hoa Kỳ", code = "US"},
{name = "Uruguay", code = "UY"},
{name = "Uzbekistan", code = "UZ"},
{name = "Vatican", code = "VA"},
{name = "Saint Vincent và Grenadines", code = "VC"},
{name = "Venezuela", code = "VE"},
{name = "Quần đảo Virgin thuộc Anh", code = "VG"},
{name = "Quần đảo Virgin thuộc Mỹ", code = "VI"},
{name = "Việt Nam", code = "VN"},
{name = "Vanuatu", code = "VU"},
{name = "Wallis và Futuna", code = "WF"},
{name = "Samoa", code = "WS"},
{name = "Kosovo", code = "XK"},
{name = "Yemen", code = "YE"},
{name = "Mayotte", code = "YT"},
{name = "Nam Phi", code = "ZA"},
{name = "Zambia", code = "ZM"},
{name = "Zimbabwe", code = "ZW"}
}
local function speakText(text)
if service and service.speak then
service.speak(text)
end
end
local NAI_SUBAH_NAME = "Nai Subah Web Radio"
local NAI_SUBAH_SEARCH = "Nayi Subah Web Radio, Nayee Subah Web Radio, نئی صبح ویب ریڈیو"
local function isNaiSubahStream(url)
  if type(url) ~= "string" then return false end
  local host, path = url:match("^https?://([^/?#]+)([^?#]*)")
  return host ~= nil and host:lower():gsub(":%d+$", "") == "nsradio.jvsn.net" and
    path == "/radio/8000/radio.mp3"
end
local function canonicalStationName(name, url)
  return isNaiSubahStream(url) and NAI_SUBAH_NAME or name
end
local function matchesSavedStation(station, query)
  if query == "" then return true end
  local text = station.name
  if isNaiSubahStream(station.url) then text = text .. " " .. NAI_SUBAH_SEARCH end
  return text:lower():find(query:lower(), 1, true) ~= nil
end
local function loadFavorites()
local fav_json = prefs.getString("favorites", "[]")
favorites_list = cjson.decode(fav_json)
for _, station in ipairs(favorites_list) do station.name = canonicalStationName(station.name, station.url) end
end
local function saveFavorites()
editor.putString("favorites", cjson.encode(favorites_list))
editor.apply()
end
local function isFavorite(url)
for i, v in ipairs(favorites_list) do
if v.url == url then return i end
end
return false
end
local pins = {list = {}, dead = {
  "http://13.bteradio.com:9090/THEBUCK",
  "http://14923.live.streamtheworld.com:3690/AFN_CTY_SC",
  "http://14943.live.streamtheworld.com/AFN_VCE_SC",
  "http://15113.live.streamtheworld.com/SAM07AAC007_SC",
  "http://15723.live.streamtheworld.com:3690/WONEFMAAC_SC",
  "http://17643.live.streamtheworld.com:80/WPBBFMAACHI.aac",
  "http://17793.live.streamtheworld.com/AFN_GRV_SC",
  "http://22213.live.streamtheworld.com/AFN_FAN_SC",
  "http://22653.live.streamtheworld.com/AFN_SEA_SC",
  "http://22713.live.streamtheworld.com:80/SUNO917_SC",
  "http://24923.live.streamtheworld.com/AFN_GRV_SC",
  "http://26353.live.streamtheworld.com/CKBLFMAAC_SC",
  "http://air.pc.cdn.bitgravity.com/air/live/pbaudio012/playlist.m3u8",
  "http://air.pc.cdn.bitgravity.com/air/live/pbaudio138/playlist.m3u8",
  "http://air.pc.cdn.bitgravity.com/air/live/pbaudio155/playlist.m3u8",
  "http://ais-sa2.cdnstream1.com/1992_128.mp3",
  "http://beats.seediffusion.cc:8005/live.mp3",
  "http://cc.vmakerhost.com:8147/stream",
  "http://cheddar.streamguys1.com/live-aac",
  "http://comet.shoutca.st:8074/",
  "http://cressida.shoutca.st:8959/;",
  "http://edge-audio-03-gos2.sharp-stream.com/khushkhabri.mp3",
  "http://equinox.shoutca.st:8788/;",
  "http://eu1.reliastream.com:7103/stream",
  "http://hestia.cdnstream.com/1528_128",
  "http://hi5.1980s.fm/;stream.mp3",
  "http://hi5.adagio.fm/;stream.mp3",
  "http://hoth.alonhosting.com:1100/;",
  "http://ic.streann.com:8000/actualidadam.ogg",
  "http://icecast.klbp.org:8000/stream",
  "http://live.monitorlongisland.com/gmrs-bridgecomm.mp3",
  "http://main.weefmgrenada.com:5032/",
  "http://media-ice.radiodns.ru/humour.m3u8",
  "http://media-ice.radiodns.ru/romantika.m3u8",
  "http://ohmi-design.com:8170/;",
  "http://old.sgpc.net/hukumnama/jpeg%20hukamnama/katha.mp3",
  "http://onair.dancewave.online:8080/dance.aac",
  "http://peridot.streamguys.com:7150/Tarana.aac",
  "http://philae.shoutca.st:8640/naat",
  "http://radioe.dns.osho.com:8348/live",
  "http://radiopadmabd.radioca.st:9109/radiopadma",
  "http://radyobozcaada.canliyayinda.com:4000/stream",
  "http://rosetta.shoutca.st:8232/stream",
  "http://s0.cdn1.iranseda.ir:1935/liveedge/radio-monasebati/chunklist_w38298230.m3u8",
  "http://s0.cdn1.iranseda.ir:1935/liveedge/radio-salamat/chunklist_w902576092.m3u8",
  "http://s0.cdn1.iranseda.ir:1935/liveedge/radio-talavat/chunklist_w2140215930.m3u8",
  "http://s0.cdn1.iranseda.ir:1935/liveedgeprovincial/radio-booshehr/playlist.m3u8",
  "http://s0.cdn1.iranseda.ir:1935/liveedgeprovincial/radio-esfahan/playlist.m3u8",
  "http://s0.cdn1.iranseda.ir:1935/liveedgeprovincial/radio-fars/playlist.m3u8",
  "http://s0.cdn1.iranseda.ir:1935/liveedgeprovincial/radio-hormozgan/playlist.m3u8",
  "http://s0.cdn1.iranseda.ir:1935/liveedgeprovincial/radio-khoozestan/playlist.m3u8",
  "http://s0.cdn1.iranseda.ir:1935/liveedgeprovincial/radio-mazandaran/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-eghtesad/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-english/chunklist_w1656473412.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-farhang/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-goftego/chunklist_w755519715.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-iran/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-javan/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-maaref/chunklist_w315273789.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-nama-ava/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-namayesh/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-payam/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-quran/chunklist_w847745462.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-saba/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-tehran/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-varzesh/playlist.m3u8",
  "http://s1.cdn1.iranseda.ir:1935/liveedge/radio-ziarat/chunklist_w2134049895.m3u8",
  "http://s1.cdn2.iranseda.ir:1935/liveedge/radio-quran/chunklist_w1668184178.m3u8",
  "http://s47.myradiostream.com:12804/listen.m4a",
  "http://s6.myradiostream.com:15054/",
  "http://s9.voscast.com:7402/",
  "http://stream.acbradio.org:8000/mainstream.mp3",
  "http://stream.bnr.bg:8011/horizont.aac",
  "http://stream3.hndt.com/now/8bplFuwp/playlist.m3u8",
  "http://streamingp.shoutcast.com/JamendoLounge",
  "http://uk1.streamingpulse.com:7028/stream",
  "http://usa5.fastcast4u.com:2012/live",
  "http://velocitynetdsl.com:8000/dtrs",
  "http://vladfm.ru:8000/ara",
  "https://14553.live.streamtheworld.com:443/XHTO_FMAAC.aac",
  "https://14613.live.streamtheworld.com:443/RADIO_OLIVE_RETRO_S03_SC",
  "https://14613.live.streamtheworld.com:443/RADIO_SUNO_MELODY_S06.mp3",
  "https://14613.live.streamtheworld.com:443/RADIO_SUNO_TAMIL_S01.mp3",
  "https://14923.live.streamtheworld.com:443/KCALFMAAC.aac",
  "https://14943.live.streamtheworld.com:443/KJKEFMAAC.aac",
  "https://14983.live.streamtheworld.com:443/RADIO_OLIVE_CLUB_S04AAC.aac",
  "https://14983.live.streamtheworld.com:443/RADIO_SUNO_MELODY_S06.mp3",
  "https://15693.live.streamtheworld.com:443/KRVFFMAAC.aac",
  "https://18003.live.streamtheworld.com:443/XLTNFM_SC",
  "https://18163.live.streamtheworld.com:443/WNWVFMAAC_SC",
  "https://18243.live.streamtheworld.com:443/KEBCAMAAC.aac",
  "https://18423.live.streamtheworld.com:443/KGUFMAAC.aac",
  "https://18433.live.streamtheworld.com/BYB_RADIO.mp3",
  "https://22223.live.streamtheworld.com:443/WETAFM.mp3",
  "https://22533.live.streamtheworld.com:443/SUNO917_SC",
  "https://22603.live.streamtheworld.com:443/SUNO917_SC",
  "https://22673.live.streamtheworld.com:443/SUNO917_SC",
  "https://23623.live.streamtheworld.com:443/OLIVE1063.mp3",
  "https://24973.live.streamtheworld.com/KDFCFM_SC",
  "https://a2.asurahosting.com/listen/cafe_nashville/radio.aac",
  "https://adxc-live.streamguys1.com/catcountry987",
  "https://ahlalqaseedfm-radio.mbc.net/ahlalqaseedfm-radio.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio013/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio016/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio017/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio019/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio036/chunklist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio037/chunklist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio041/chunklist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio041/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio044/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio045/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio052/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio059/chunklist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio068/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio070/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio075/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio076/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio082/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio083/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio087/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio090/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio102/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio109/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio110/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio134/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio135/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio136/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio137/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio138/chunklist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio143/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio150/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio154/chunklist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio173/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio174/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio176/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio177/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio192/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio194/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio203/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio212/chunklist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio212/playlist.m3u8",
  "https://air.pc.cdn.bitgravity.com/air/live/pbaudio215/playlist.m3u8",
  "https://airtime.salafwayfm.ly/",
  "https://ais-sa1.streamon.fm/7052_32k.aac",
  "https://ais-sa1.streamon.fm/7225_48k.aac",
  "https://ais-sa1.streamon.fm/7249_48k.aac",
  "https://ais-sa1.streamon.fm/7281_64k.aac",
  "https://audio-edge-hy4wy.blr.d.radiomast.io/1f7e18dd-42dc-4869-9785-a9800456b9e3",
  "https://audio-edge-hy4wy.blr.d.radiomast.io/475ebed1-595e-4717-b888-64fe8fc6b09f",
  "https://azura.shoutca.st/radio/8200/radio.mp3",
  "https://bcovlive-a.akamaihd.net/re8d9f611ee4a490a9bb59e52db91414d/us-east-1/734546207001/playlist.m3u8",
  "https://bollyvibes.radioca.st/stream",
  "https://bonneville.cdnstream1.com/2622_48.aac",
  "https://bonneville.cdnstream1.com/2624_48.aac",
  "https://broadcastify.cdnstream1.com/32452",
  "https://broadcastify.cdnstream1.com/5829",
  "https://bud.streampanel.net:6257/stream",
  "https://c5.radioboss.fm:18224/stream",
  "https://cast1.torontocast.com:1335/stream",
  "https://cast5.asurahosting.com/proxy/spooler/stream",
  "https://cdn.voscast.com/resources/?key=4e1e2d7ac97ea7ad9493c529df2ab16c&c=wmp",
  "https://circle-vizio.amagi.tv/playlist.m3u8",
  "https://content.uplynk.com/channel/3324f2467c414329b3b0cc5cd987b6be.m3u8",
  "https://content.uplynk.com/channel/ext/f05837c508c44712aa7129d531f7dbe6/wtvd_24x7_news.m3u8",
  "https://cp11.serverse.com/proxy/skyradio/stream",
  "https://crystalout.surfernetwork.com:8001/WNOV-AM_MP3",
  "https://d30x5vsa85tvmd.cloudfront.net/v1/master/3722c60a815c199d9c0ef36c5b73da68a62b09d1/cc-7y561g9sa9uht/index.m3u8",
  "https://das-edge11-live365-dal03.cdnstream.com/a10252",
  "https://das-edge11-live365-dal03.cdnstream.com/a97770",
  "https://das-edge16-live365-dal02.cdnstream.com/a79860",
  "https://dc1.serverse.com/proxy/hoj1/stream",
  "https://dc1.serverse.com/proxy/hoj2/stream",
  "https://dc1.serverse.com/proxy/hoj3/stream",
  "https://dc1.serverse.com/proxy/hoj4/stream",
  "https://dc1.serverse.com/proxy/hoj5/stream",
  "https://dc1.serverse.com/proxy/hojafrican/stream",
  "https://dc1.serverse.com/proxy/hojbengali/stream",
  "https://dc1.serverse.com/proxy/hojbible/stream",
  "https://dc1.serverse.com/proxy/hojchinese/stream",
  "https://dc1.serverse.com/proxy/hojendtime/stream",
  "https://dc1.serverse.com/proxy/hojenglish/stream",
  "https://dc1.serverse.com/proxy/hojfrenc/stream",
  "https://dc1.serverse.com/proxy/hojgujarati/stream",
  "https://dc1.serverse.com/proxy/hojhebrew/stream",
  "https://dc1.serverse.com/proxy/hojhindi/stream",
  "https://dc1.serverse.com/proxy/hojkannada/stream",
  "https://dc1.serverse.com/proxy/hojkids/stream",
  "https://dc1.serverse.com/proxy/hojkonkani/stream",
  "https://dc1.serverse.com/proxy/hojmalayalam/stream",
  "https://dc1.serverse.com/proxy/hojmanipuri/stream",
  "https://dc1.serverse.com/proxy/hojmarathi/stream",
  "https://dc1.serverse.com/proxy/hojmizo/stream",
  "https://dc1.serverse.com/proxy/hojnepali/stream",
  "https://dc1.serverse.com/proxy/hojoriya/stream",
  "https://dc1.serverse.com/proxy/hojpunjabi/stream",
  "https://dc1.serverse.com/proxy/hojtamil/stream",
  "https://dc1.serverse.com/proxy/hojtelugu/stream",
  "https://dc1.serverse.com/proxy/hojurdu/stream",
  "https://devaprasannam-a9media.radioca.st/stream",
  "https://eu10.fastcast4u.com/clubfmuae",
  "https://eu8.fastcast4u.com/proxy/itsmajidshabbir/stream/;",
  "https://fm.radio882.com/radio/8010/tamil.mp3",
  "https://free.rcast.net/67041",
  "https://free.rcast.net/68750",
  "https://gmusto.radioca.st/mp3",
  "https://hls.azpm.org/t-fmp4/FLAC/KUAT_FLAC.m3u8",
  "https://hts06.brascast.com:10182/live",
  "https://ic.streann.com/actualidadam.ogg",
  "https://ic6.101.ru:8000/stream/pro/aac/64/163",
  "https://ice1.streeemer.com:8020/radio.mp3",
  "https://ice23.securenetsystems.net/KSAM",
  "https://ice41.securenetsystems.net/KQFN",
  "https://ice7.securenetsystems.net/KPCH",
  "https://ice7.securenetsystems.net/KVPIFM",
  "https://iceant.eclipse-streaming.co.za:8443/TWR-music.mp3",
  "https://kathy.torontocast.com/Badlandsclassicrockmobile",
  "https://kncjstream.com:8443/live",
  "https://l3.itworkscdn.net/asharqradioalive/asharqradioa/icecast.audio",
  "https://lakshyapar.getstreamhosting.com:8100/stream",
  "https://live.cmr24.net/CMR/CMR-MQ/icecast.audio",
  "https://live.cmr24.net/CMR/Desi_Music-MQ/icecast.audio",
  "https://live.cmr24.net/CMR/TamilHD-HQ/icecast.audio",
  "https://live.cmr24.net/CMR/TamilHD-MQ/icecast.audio",
  "https://live.radiospinner.com/tmsphrcbrks-96",
  "https://liveradio.lexiconcpl.com:8443/radiobindaas.mp3",
  "https://maggie.torontocast.com:9030/stream",
  "https://mehramedia.in:3021/;",
  "https://mhariraa.radioca.st/stream",
  "https://moodfm-radio.mbc.net/moodfm-radio.m3u8",
  "https://mwc.streamguys1.com/wnfl-aac",
  "https://my4.radiolize.com/radio/8110/radio.mp3",
  "https://nwm.streamguys1.com/ktis-fm-1",
  "https://onair.punnagairadio.com/punnagairadiohd/stream",
  "https://orbit.citrus3.com:8256/stream",
  "https://ott.livelegitpro.in/pusa/sudarshantv/tracks-a1/index.fmp4.m3u8",
  "https://ovps1.ulcast.com:8010/1",
  "https://peridot.streamguys1.com:7150/RFTwo",
  "https://peridot.streamguys1.com:7150/Tarana.aac",
  "https://playerservices.streamtheworld.com/api/livestream-redirect/HYD_ENG_ESTAAC.aac",
  "https://playerservices.streamtheworld.com/api/livestream-redirect/HYD_ENG_PSTAAC.aac",
  "https://playerservices.streamtheworld.com/api/livestream-redirect/HYD_TEL_ESTAAC.aac",
  "https://playerservices.streamtheworld.com/api/livestream-redirect/HYD_TEL_PSTAAC.aac",
  "https://poclive-indiatvnews.akamaized.net/hlslive/Admin/px0219297/live/digital/chunklist_0.m3u8",
  "https://prod-100-24-6-34.amperwave.net/longisland-wbazfmaac-ibc1",
  "https://prod-3-238-155-54.amperwave.net/townsquare-wshkfmaac-ibc3",
  "https://prod-44-204-250-83.amperwave.net/townsquare-krnafmaac-hlsc3.m3u8",
  "https://prod-54-162-171-6.amperwave.net/press-wwzyfmaac-hlsc1.m3u8/",
  "https://qp-pldt-live-grp-05-prod.akamaized.net/out/u/radyo5_qp.m3u8",
  "https://quraanfm-radio.mbc.net/quraanfm-radio.m3u8",
  "https://qurango.net/radio/mohammed_ayyub",
  "https://radio.anetcomputers.com/listen/anet_sports/radio.mp3",
  "https://radio.christmas247.rocks/listen/christmas247/320.mp3",
  "https://radio.oznowradio.com.au:8443/oznow",
  "https://radio.sutekihost.com/listen/bgmvibes/radio.mp3",
  "https://radiodhaakad.com:8000/live",
  "https://radiopetti.out.airtime.pro/radiopetti_a",
  "https://s3.amazonaws.com/cnn-assets/app-assets/cnn-lite/liteaudio.m3u8",
  "https://s3.radio.co/s04c274fc8/listen",
  "https://s4.cdn3.iranseda.ir/liveedgeprovincial/radio-kordestan/playlist.m3u8",
  "https://s4.voscast.com:8735/stream",
  "https://s6.citrus3.com:8396/stream",
  "https://s6.myradiostream.com/:15054/;",
  "https://schedule.radiolemonlive.com:7443/listen/radio_lemon_live_bangalore/live",
  "https://schedule.radiolemonlive.com:7443/radio/8000/live",
  "https://server6.radio-streams.net:18048/stream",
  "https://shripadradio.radioca.st/",
  "https://sonic-ca.instainternet.com/8184/stream",
  "https://sonic.onlineaudience.co.uk/8114/stream",
  "https://sonic.onlineaudience.co.uk/8140/stream",
  "https://sp.radiotamilonline.com/8006/stream",
  "https://spserver.sscast2u.in/8166/stream",
  "https://spserver.sscast2u.in/dindigulcityfm/stream",
  "https://spserver.sscast2u.in/isaitamilfm/stream",
  "https://spserver.sscast2u.in/kodaiaruvifm/stream",
  "https://spserver.sscast2u.in/madhuramradio/stream",
  "https://spserver.sscast2u.in/melurragamfm/stream",
  "https://spserver.sscast2u.in/valasaivanoli/stream",
  "https://stream.42netmedia.com:8443/sc_gyor1",
  "https://stream.885fm.org/2",
  "https://stream.gmanews.tv/ioslive/livestream/playlist.m3u8",
  "https://stream.justneed.in:2087/listen/radio_dunia/radio.mp3",
  "https://stream.radio.co/sbdda28f12/listen",
  "https://stream.studio247.io:8002/boostfm/;*.nsv",
  "https://stream.vovmedia.vn/vov5",
  "https://stream.zeno.fm/4g65yz9gg0quv",
  "https://stream.zeno.fm/d4aec85tn2zuv",
  "https://stream.zeno.fm/s96ccqggr2zuv",
  "https://stream.zeno.fm/tn1b0xxr6x8uv",
  "https://stream.zeno.fm/uh4cw60df18uv",
  "https://stream.zeno.fm/urwuvrz28gtuv",
  "https://stream.zeno.fm/wvgdx4th644uv",
  "https://stream.zenolive.com/xh2e8vsz1uquv",
  "https://streaming.radio.co/s10390b639/listen",
  "https://streaming.radiojat.rs/love.mp3",
  "https://streaming.shoutcast.com/100-hip-hop-and-rnb-fm",
  "https://streamingv2.shoutcast.com/Ambiance-Reggae",
  "https://streams.abidingradio.com:7850/stream",
  "https://streams1.infowars.com/stream/3/",
  "https://svs.itworkscdn.net/asharqradioalive/asharqradioa/playlist.m3u8",
  "https://thaalam.out.airtime.pro/thaalam_b",
  "https://unlimited2-ar.dps.live/cnn-ar/aac/icecast.audio",
  "https://usa15.fastcast4u.com/proxy/radiomall/stream",
  "https://vip5.fastcast4u.com/proxy/sniadj22/stream",
  "https://wanasahfm-radio.mbc.net/wanasahfm-radio.m3u8",
  "https://wanasahfm-radio.mbc.net/wanasahfm-radio_1.m3u8",
  "https://webradio.tda.dz/Chaine3_64K.mp3",
  "https://www.streamvortex.com:8444/s/11030",
  "https://zbir.out.airtime.pro/zbir_a",
  "https://whmsonic.radio.gov.pk:7000/Dikhan",
}}
function pins.load()
  local ok, data = pcall(cjson.decode, prefs.getString("pinned", "[]"))
  pins.list = ok and type(data) == "table" and data or {}
end
function pins.index(url)
  for i, v in ipairs(pins.list) do
    if v.url == url then return i end
  end
  return false
end
function pins.toggle(station)
  local i = pins.index(station.url)
  if i then
    table.remove(pins.list, i)
  else
    table.insert(pins.list, 1, {name = station.name, url = station.url,
      countrycode = station.countrycode or "", tags = station.tags or ""})
  end
  editor.putString("pinned", cjson.encode(pins.list))
  editor.apply()
  return not i
end
function pins.first(list)
  local top, rest = {}, {}
  for _, v in ipairs(list) do
    if pins.index(v.url) then top[#top + 1] = v else rest[#rest + 1] = v end
  end
  for _, v in ipairs(rest) do top[#top + 1] = v end
  return top
end
local function loadHistory()
local hist_json = prefs.getString("history", "[]")
history_list = cjson.decode(hist_json)
for _, station in ipairs(history_list) do station.name = canonicalStationName(station.name, station.url) end
end
local function saveHistory()
editor.putString("history", cjson.encode(history_list))
editor.apply()
end
local function loadManual()
local man_json = prefs.getString("manual_radios", "[]")
manual_list = cjson.decode(man_json)
end
local function saveManual()
editor.putString("manual_radios", cjson.encode(manual_list))
editor.apply()
end
local function addToHistory(station)
for i, v in ipairs(history_list) do
if v.url == station.url then
table.remove(history_list, i)
break
end
end
table.insert(history_list, 1, station)
if #history_list > 100 then
table.remove(history_list, #history_list)
end
saveHistory()
end
local function releasePlayer()
if player ~= nil then
if player.isPlaying() then player.stop() end
player.release()
player = nil
end
end
local function toggleLoadingState(isLoading, message, keepListVisible)
if isLoading then
tv_loading.setText(message or "Loading...")
tv_loading.setVisibility(View.VISIBLE)
lv_stations.setVisibility(keepListVisible and View.VISIBLE or View.GONE)
else
tv_loading.setVisibility(View.GONE)
lv_stations.setVisibility(View.VISIBLE)
end
end
local navRows = {}
local function renderList(data, adapter, success_message, navigation)
station_list = data
navRows = navigation or {}
-- ArrayAdapter mutators notify by default. Publish all changes together.
adapter.setNotifyOnChange(false)
adapter.clear()
for i=1, #data do
adapter.add(pins.index(data[i].url) and ("Pinned: " .. data[i].name) or data[i].name)
end
for _, row in ipairs(navRows) do adapter.add(row[1]) end
adapter.notifyDataSetChanged()
if success_message then
speakText(success_message)
end
end
-- The owner must publish these radio files at this approved repository first.
-- Empty keeps network features disabled without affecting Radio Browser or local data.
local RADIO_REPO = "samiullah03444428450-boop/Sami_Sky_Radio"
local RADIO_ROOT = RADIO_REPO ~= "" and ("https://raw.githubusercontent.com/" .. RADIO_REPO .. "/main/") or nil
local COMMUNITY_INTERVAL = 30 * 60 * 1000
local COMMUNITY_CACHE = "radio_community_stations_v1"
local MAX_CATALOGUE_BYTES = 2 * 1024 * 1024
local MAX_UPDATE_BYTES = 512 * 1024
local community = {stations = {}, state = "never", busy = false}
local radioDialogOpen = false
local radioHandler = Handler()
local communityTick, updateTick, updateDialog, updateBusy, updateUserNotice
local updateHandler = Handler(Looper.getMainLooper())
local runningScript = debug and debug.getinfo and debug.getinfo(1, "S").source or ""
local function trim(s)
  return (s:match("^%s*(.-)%s*$"))
end
local function radioToast(s)
  Toast.makeText(this, s, Toast.LENGTH_LONG).show()
end
local function stationUrl(raw)
  if type(raw) ~= "string" or #raw > 2048 then return nil end
  local url = trim(raw)
  if url:find("[%s%c\\]") or url:find("#", 1, true) then return nil end
  local authority = url:match("^https?://([^/?#]+)")
  if not authority then return nil end
  local host, port = authority:match("^([%w%.%-]+):?(%d*)$")
  if not host or (port ~= "" and (tonumber(port) < 1 or tonumber(port) > 65535)) then return nil end
  host = host:lower()
  if not host:match("%.[a-z][a-z%d%-]*$") or host:find("%.%.") or
     host:match("%.localhost$") or host:match("%.local$") or
     host:match("%.internal$") or host:match("%.onion$") then return nil end
  return url
end
local function decodeCommunity(body)
  if type(body) ~= "string" or #body > MAX_CATALOGUE_BYTES then return nil end
  -- cjson maps both [] and {} to an empty Lua table, so require an array.
  if not body:match("^%s*%[") then return nil end
  local ok, data = pcall(cjson.decode, body)
  if not ok or type(data) ~= "table" or #data > 5000 then return nil end
  local stations, seen = {}, {}
  for _, row in ipairs(data) do
    if type(row) ~= "table" or type(row.name) ~= "string" or #row.name > 300 then return nil end
    local name, url = trim(row.name), stationUrl(row.url)
    if name == "" or name:find("%c") or not url then return nil end
    if not seen[url] then
      local code = type(row.countrycode) == "string" and row.countrycode:upper() or ""
      if not code:match("^[A-Z][A-Z]$") then code = "" end
      stations[#stations + 1] = {name = canonicalStationName(name, url), url = url, countrycode = code,
        tags = type(row.tags) == "string" and row.tags:sub(1, 600) or "",
        aliases = type(row.aliases) == "string" and row.aliases:sub(1, 300) or ""}
      if type(row.alt) == "table" then
        local alt = {}
        for i, other in ipairs(row.alt) do
          if i > 20 then break end
          if type(other) == "string" and #other <= 2048 then alt[#alt + 1] = other end
        end
        stations[#stations].alt = alt
      end
      seen[url] = true
    end
  end
  return stations
end
local function startCommunity(options)
  local saved = prefs.getString(COMMUNITY_CACHE, "")
  community.stations = decodeCommunity(saved) or {}
  community.saved = saved
  community.state = RADIO_ROOT and "never" or "unpublished"
  local function refresh(notify)
    if not RADIO_ROOT then
      if notify then radioToast("The shared station list is not published yet.") end
      return
    end
    if community.busy then
      if notify then radioToast("Already refreshing shared stations.") end
      return
    end
    community.busy = true
    local function completed(code, body)
      community.busy = false
      local stations = code == 200 and decodeCommunity(body) or nil
      local priorState, priorBody = community.state, community.saved
      if stations then
        if body ~= priorBody then community.stations = stations end
        community.saved, community.state = body, "fresh"
        if body ~= priorBody then prefs.edit().putString(COMMUNITY_CACHE, body).apply() end
      else
        community.state = "offline"
      end
      if not radioDialogOpen then return end
      local mode = spin_view.getSelectedItemPosition()
      if mode == 0 and (community.saved ~= priorBody or community.state ~= priorState or notify) then
        reloadData(options.adapter, edt_search.getText().toString(), true)
      end
      if notify then
        radioToast(stations and ("Shared station list refreshed (" .. #stations .. ").") or
          "Couldn't refresh shared stations. Keeping the last saved list.")
      end
    end
    if not pcall(Http.get, RADIO_ROOT .. "stations.json", completed) then completed(-1) end
  end
  refresh(false)
  if RADIO_ROOT then
    communityTick = Runnable{run = function()
      if not radioDialogOpen then return end
      refresh(false)
      radioHandler.postDelayed(communityTick, COMMUNITY_INTERVAL)
    end}
    radioHandler.postDelayed(communityTick, COMMUNITY_INTERVAL)
  end
  return refresh
end
local function versionParts(raw)
  if type(raw) ~= "string" or #raw > 32 then return nil end
  local text = trim(raw)
  local a, b, c = text:match("^(%d+)%.(%d+)%.(%d+)$")
  if not a then
    a, b = text:match("^(%d+)%.(%d+)$")
    c = "0"
  end
  if not a or #a > 5 or #b > 5 or #c > 5 then return nil end
  return {tonumber(a), tonumber(b), tonumber(c)}, text
end
local function displayVersion(version)
  local parts = versionParts(version)
  if not parts then return version end
  if parts[1] == 1 and parts[2] == 3 and parts[3] == 2 then return "1.3.1" end
  local base = parts[1] .. "." .. parts[2]
  return parts[3] == 0 and base or (base .. "." .. parts[3])
end
local function isNewVersion(candidate, baseline)
  local a, b = versionParts(candidate), versionParts(baseline)
  if not a or not b then return false end
  for i = 1, 3 do
    if a[i] ~= b[i] then return a[i] > b[i] end
  end
  return false
end
local function radioVersionIn(body)
  return body:match('^%-%- Online Radio Player\r?\nlocal RADIO_VERSION = "([%d%.]+)"\r?\n')
end
local function writeRadioFile(path, body)
  local f = io.open(path, "wb")
  if not f then return false end
  local written = f:write(body)
  local closed = f:close()
  return written and closed
end
local function installRadioUpdate(body, expectedVersion, source)
  if type(body) ~= "string" or #body > MAX_UPDATE_BYTES or body:find("\0", 1, true) or
     radioVersionIn(body) ~= expectedVersion then return false end
  local compile = loadstring or load
  -- Compilation checks syntax only. Never execute downloaded code here.
  if not compile or not compile(body, "@radio-update") then return false end
  local path = source:match("^@(/[^\r\n]+/main%.lua)$")
  if not path then return false end
  local current = io.open(path, "rb")
  if not current then return false end
  local original = current:read(MAX_UPDATE_BYTES + 1)
  current:close()
  if not original or #original > MAX_UPDATE_BYTES or radioVersionIn(original) ~= RADIO_VERSION then return false end
  local temp, backupTemp, backup = path .. ".radio-new", path .. ".backup-new", path .. ".bak"
  if not writeRadioFile(temp, body) or not writeRadioFile(backupTemp, original) or
     not os.rename(backupTemp, backup) or not os.rename(temp, path) then
    os.remove(temp)
    os.remove(backupTemp)
    return false
  end
  return true
end
-- Follow the Roman Urdu Typer's accessibility overlay and restart flow, while
-- retaining this plugin's version validation, backup, and atomic install.
local function showRadioUpdateDialog(builder, track)
  local dialog = builder.create()
  local window = dialog.getWindow()
  if service and window then window.setType(WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY) end
  if track then
    updateDialog = dialog
    dialog.setOnDismissListener(DialogInterface.OnDismissListener{onDismiss = function()
      if updateDialog == dialog then updateDialog = nil end
    end})
  end
  dialog.show()
  return dialog
end
local function updateGet(url, timeout, callback)
  local done = false
  local function finish(code, body)
    if done then return end
    done = true
    callback(code, body)
  end
  local alarm = Runnable{run = function() finish(-1) end}
  updateHandler.postDelayed(alarm, timeout)
  local function receive(code, body)
    updateHandler.post(Runnable{run = function()
      updateHandler.removeCallbacks(alarm)
      finish(code, body)
    end})
  end
  if not pcall(Http.get, url, receive) then receive(-1) end
end
local function releaseNotes(version, code, body)
  if code == 200 and type(body) == "string" and #body <= 256 * 1024 then
    local ok, release = pcall(cjson.decode, body)
    if ok and type(release) == "table" and release.tag_name == "v" .. version and type(release.body) == "string" then
      local text = trim(release.body:gsub("%c", function(c) return (c == "\n" or c == "\t") and c or "" end))
      if #text > 0 and #text <= 1500 then return text end
    end
  end
  return "Release notes are unavailable right now."
end
local function checkRadioUpdate(manual)
  if not RADIO_ROOT then
    if manual then radioToast("The radio update channel is not published yet.") end
    return
  end
  if not radioDialogOpen or updateDialog then return end
  if updateBusy then
    if manual then updateUserNotice = true end
    return
  end
  updateBusy, updateUserNotice = true, manual
  updateGet(RADIO_ROOT .. "version.txt", 8000, function(code, body)
    local notify = updateUserNotice
    updateUserNotice = false
    if not radioDialogOpen then updateBusy = false; return end
    local parts, online = versionParts(body)
    if code ~= 200 or not parts then
      updateBusy = false
      if notify then radioToast("Could not check for plugin updates.") end
      return
    end
    if not isNewVersion(online, RADIO_VERSION) then
      updateBusy = false
      if notify then
        local message = "You are already using the latest version"
        radioToast(message)
        speakText(message)
      end
      return
    end
    local function fetchUpdate(dialog)
      if updateBusy or not radioDialogOpen then return end
      updateBusy = true
      dialog.dismiss()
      local builder = AlertDialog.Builder(service or activity or this)
      builder.setTitle("Updating...")
      builder.setCancelable(false)
      local progress = showRadioUpdateDialog(builder, true)
      updateGet(RADIO_ROOT .. "main.lua", 20000, function(responseCode, sourceText)
        updateBusy = false
        if not radioDialogOpen then return end
        local ok, installed = false, false
        if responseCode == 200 then ok, installed = pcall(installRadioUpdate, sourceText, online, runningScript) end
        progress.dismiss()
        if ok and installed then
          if thinhdlg then thinhdlg.dismiss() end
          updateHandler.postDelayed(Runnable{run = function()
            local success = AlertDialog.Builder(service or activity or this)
            success.setTitle("Update successful, restart to continue")
            success.setPositiveButton("OK", nil)
            showRadioUpdateDialog(success, false)
          end}, 500)
        else
          local failed = AlertDialog.Builder(service or activity or this)
          failed.setTitle("Update failed")
          failed.setMessage("Your current plugin was kept. Try Check updates again, or import the .ppk from Downloads.")
          failed.setPositiveButton("OK", nil)
          showRadioUpdateDialog(failed, true)
        end
      end)
    end
    local visibleVersion = displayVersion(online)
    local notesUrl = "https://api.github.com/repos/" .. RADIO_REPO .. "/releases/tags/v" .. visibleVersion
    updateGet(notesUrl, 3000, function(notesCode, notesBody)
      updateBusy = false
      if not radioDialogOpen then return end
      local builder = AlertDialog.Builder(service or activity or this)
      builder.setTitle("Update available")
      builder.setMessage("Online Radio Player " .. visibleVersion .. " is available. Installed: " .. RELEASE_VERSION ..
        ".\n\nWhat's new\n" .. releaseNotes(visibleVersion, notesCode, notesBody))
      builder.setNegativeButton("Later", nil)
      builder.setPositiveButton("Update now", {onClick = fetchUpdate})
      showRadioUpdateDialog(builder, true)
    end)
  end)
end

local function showAddManualDialog(adapter)
local addLayout = {
LinearLayout,
orientation = "vertical",
layout_width = "fill",
layout_height = "wrap_content",
padding = "16dp",
{EditText,
id = "edt_manual_name",
hint = "Radio station name",
layout_width = "fill",
layout_height = "wrap_content",
},
{EditText,
id = "edt_manual_url",
hint = "Stream URL",
layout_width = "fill",
layout_height = "wrap_content",
layout_marginTop = "10dp",
},
{LinearLayout,
orientation = "horizontal",
layout_width = "fill",
layout_height = "wrap_content",
layout_marginTop = "15dp",
{Button,
text = "Cancel",
layout_width = "0dp",
layout_height = "wrap_content",
layout_weight = 1,
onClick = function() addDlg.dismiss() end
},
{Button,
text = "OK",
layout_width = "0dp",
layout_height = "wrap_content",
layout_weight = 1,
onClick = function()
local name = edt_manual_name.getText().toString()
local url = edt_manual_url.getText().toString()
if name ~= "" and url ~= "" then
table.insert(manual_list, {name = name, url = url})
saveManual()
speakText("Added station " .. name)
addDlg.dismiss()
reloadData(adapter, edt_search.getText().toString())
else
Toast.makeText(this, "Please enter all information", Toast.LENGTH_SHORT).show()
end
end
}
}
}
addDlg = LuaDialog(this)
addDlg.setView(loadlayout(addLayout))
addDlg.setTitle("Add Manual Radio")
addDlg.show()
end
local browsePage, browseKey = 0, ""
local currentCategory = ""
local defaultCategories = {"classical", "country", "dance", "jazz", "news", "pop", "religious", "rock", "sports", "talk"}
local liveCategories
local function tagsOf(value)
  local tags, seen = {}, {}
  if type(value) ~= "string" then return tags end
  for item in value:gmatch("[^,]+") do
    local tag = trim(item):lower()
    if tag ~= "" and #tag <= 80 and not tag:find("%c") and tag ~= "n/a" and not seen[tag] then
      tags[#tags+1] = tag
      seen[tag] = true
    end
  end
  return tags
end
local function hasCategory(tags, category)
  if category == "" then return true end
  for _, tag in ipairs(tagsOf(tags)) do if tag == category then return true end end
  return false
end
local function streamKey(url)
  if type(url) ~= "string" then return nil end
  local scheme, authority, suffix = trim(url):match("^(https?)://([^/?#]+)(.*)$")
  if not scheme then return nil end
  local host = authority:lower():gsub(scheme == "https" and ":443$" or ":80$", "")
  local path, tail = suffix:match("^([^?#]*)(.*)$")
  -- StreamTheWorld changes server numbers; the mount name identifies the station.
  if host:find("streamtheworld%.com") then
    local mount = path:match("([^/]+)/*$")
    if mount then return "stw:" .. mount:upper():gsub("%..*$", ""):gsub("_SC$", ""):gsub("AAC$", "") end
  end
  -- Radio Pakistan uses one port per channel, whatever the path (port 7000 is shared).
  if host:find("^whmsonic%.radio%.gov%.pk:") and not host:find(":7000$") then return host end
  tail = tail:gsub("#.*$", "")
  local query = tail:lower()
  if query:find("^%?type=http") or query:find("^%?nocache=") or query:find("^%?ver=") or
     query:find("^%?rj%-") or query:find("^%?funcafe") then tail = "" end
  path = path:gsub("/;stream%.mp3$", ""):gsub("/;stream%.nsv$", ""):gsub("[/;]+$", "")
  return host .. path .. tail
end
-- Keep a single, repeat-free browse session per search, including across pages.
-- A matching shared record takes precedence so its display name and link survive.
local browseSession
local function nameCountryKey(name, country)
  if type(country) ~= "string" or not country:match("^[A-Za-z][A-Za-z]$") then return nil end
  local normalized = name:lower():gsub("[%s%p]", "")
  if normalized == "" then return nil end
  return country:upper() .. ":" .. normalized
end
local function appendKey(keys, prefix, key)
  if key then keys[#keys + 1] = prefix .. key end
end
local function reserveKeys(seen, keys)
  local duplicate = false
  for _, key in ipairs(keys) do if seen[key] then duplicate = true end end
  for _, key in ipairs(keys) do seen[key] = true end
  return not duplicate
end
local function newBrowseSession(identity, query, country, category, sort)
  local session = {identity = identity, catalogue = community.stations, api = active_api,
    common = {}, nextCommon = 1, seen = {}, live = {}, nextLive = 1, offset = 0,
    combined = {}, done = active_api == "", sort = sort}
  local needle = query:lower()
  for _, url in ipairs(pins.dead) do
    local keys = {}
    appendKey(keys, "url:", streamKey(url))
    reserveKeys(session.seen, keys)
  end
  -- Pinned stations open the list whenever they match the current filters.
  for _, station in ipairs(pins.list) do
    local code = station.countrycode or ""
    if (country == "ALL" or code == "" or code == country) and hasCategory(station.tags or "", category) and
       matchesSavedStation(station, query) then
      local keys = {}
      appendKey(keys, "url:", streamKey(station.url))
      appendKey(keys, "station:", nameCountryKey(station.name, code))
      session.seen["url:" .. (streamKey(station.url) or "")] = nil
      reserveKeys(session.seen, keys)
      session.combined[#session.combined+1] = station
    end
  end
  for _, station in ipairs(community.stations) do
    local haystack = (station.name .. " " .. station.countrycode .. " " ..
      station.tags .. " " .. station.aliases .. (isNaiSubahStream(station.url) and (" " .. NAI_SUBAH_SEARCH) or "")):lower()
    if (country == "ALL" or station.countrycode == country) and hasCategory(station.tags, category) and
       (needle == "" or haystack:find(needle, 1, true)) then
      local keys = {}
      appendKey(keys, "url:", streamKey(station.url))
      appendKey(keys, "station:", nameCountryKey(station.name, station.countrycode))
      if reserveKeys(session.seen, keys) then
        session.common[#session.common+1] = station
        for _, other in ipairs(station.alt or {}) do
          local key = streamKey(other)
          if key then session.seen["url:" .. key] = true end
        end
      end
    end
  end
  if sort == 4 or sort == 5 then
    table.sort(session.common, function(a, b)
      if a.name == b.name then return a.url < b.url end
      if sort == 4 then return a.name < b.name end
      return a.name > b.name
    end)
  elseif sort == 6 then
    for i = #session.common, 2, -1 do
      local j = math.random(i)
      session.common[i], session.common[j] = session.common[j], session.common[i]
    end
  end
  return session
end
local function acceptLiveRows(session, rows)
  session.live, session.nextLive = {}, 1
  for _, row in ipairs(rows) do
    if type(row) == "table" and type(row.name) == "string" and trim(row.name) ~= "" then
      local resolved, raw = streamKey(row.url_resolved), streamKey(row.url)
      if resolved or raw then
        local keys = {}
        appendKey(keys, "url:", resolved)
        appendKey(keys, "url:", raw)
        local url = trim(resolved and row.url_resolved or row.url)
        local name = canonicalStationName(row.name, url)
        appendKey(keys, "station:", nameCountryKey(name, row.countrycode))
        if type(row.stationuuid) == "string" and row.stationuuid ~= "" then
          appendKey(keys, "id:", row.stationuuid)
        end
        if reserveKeys(session.seen, keys) then
          session.live[#session.live+1] = {name = name, url = url,
            countrycode = type(row.countrycode) == "string" and row.countrycode:upper() or "",
            tags = type(row.tags) == "string" and row.tags:sub(1, 600) or ""}
        end
      end
    end
  end
end
local function takeCombined(session)
  local common, live = session.common[session.nextCommon], session.live[session.nextLive]
  if not live and not session.done then return nil end -- Fetch another API batch before advancing.
  if not common and not live then return nil end
  local takeCommon = common and not live
  if common and live then
    if session.sort == 4 then takeCommon = common.name <= live.name
    elseif session.sort == 5 then takeCommon = common.name >= live.name
    else takeCommon = #session.combined % 5 == 0 end -- Shared stations have no live vote or play rank.
  end
  if takeCommon then
    session.nextCommon = session.nextCommon + 1
    return common
  end
  session.nextLive = session.nextLive + 1
  return live
end
local function showCategoryDialog(adapter)
  if spin_view.getSelectedItemPosition() ~= 0 then return end
  local tagsAdapter = ArrayAdapter(this, android.R.layout.simple_list_item_1)
  local active, dialog, fields = {}, LuaDialog(this), {}
  local function fill(query)
    if not dialog.isShowing() then return end
    local names, found = {}, {}
    query = trim(query):lower()
    local function add(tag)
      if #tag <= 80 and not found[tag] then names[#names+1] = tag; found[tag] = true end
    end
    for _, station in ipairs(community.stations) do
      for _, tag in ipairs(tagsOf(station.tags)) do add(tag) end
    end
    for _, tag in ipairs(liveCategories or defaultCategories) do add(tag) end
    table.sort(names)
    active = {""}
    tagsAdapter.clear()
    tagsAdapter.add("All categories")
    for _, tag in ipairs(names) do
      if query == "" or tag:find(query, 1, true) then
        active[#active+1] = tag
        tagsAdapter.add(tag)
      end
    end
    tagsAdapter.notifyDataSetChanged()
  end
  local function select(category)
    currentCategory = category
    btn_category.setText(category == "" and "All categories" or category)
    dialog.dismiss()
    reloadData(adapter, edt_search.getText().toString())
  end
  dialog.setTitle("Select category")
  dialog.setView(loadlayout({LinearLayout, orientation = "vertical", padding = "12dp",
    layout_width = "fill", layout_height = "fill",
    {EditText, id = "category_query", singleLine = true, hint = "Find a category",
      layout_width = "fill", layout_height = "wrap_content"},
    {ListView, id = "category_rows", adapter = tagsAdapter, layout_width = "fill",
      layout_height = "0dp", layout_weight = 1},
    {Button, text = "Close", onClick = function() dialog.dismiss() end,
      layout_width = "fill", layout_height = "wrap_content"}}, fields))
  dialog.show()
  fill("")
  fields.category_query.addTextChangedListener(TextWatcher{onTextChanged = function(text) fill(tostring(text)) end})
  fields.category_rows.setOnItemClickListener(AdapterView.OnItemClickListener{
    onItemClick = function(parent, view, position) if active[position+1] then select(active[position+1]) end end})
  if active_api ~= "" and not liveCategories then
    Http.get(active_api .. "/tags?order=stationcount&reverse=true&hidebroken=true&limit=250", function(code, content)
      if code ~= 200 or type(content) ~= "string" or #content > 150000 then return end
      local ok, list = pcall(cjson.decode, content)
      if not ok or type(list) ~= "table" then return end
      local array = {}
      for _, row in ipairs(list) do
        if type(row) == "table" and type(row.name) == "string" then
          local tag = trim(row.name):lower()
          if tag ~= "" and #tag <= 80 and not tag:find("%c") then array[#array+1] = tag end
        end
      end
      if #array > 0 then
        liveCategories = array
        if radioDialogOpen and dialog.isShowing() then fill(fields.category_query.getText().toString()) end
      end
    end)
  end
end

local radioRequestEpoch = 0
function reloadData(adapter, query, quiet)
if not radioDialogOpen then return end
radioRequestEpoch = radioRequestEpoch + 1
local epoch = radioRequestEpoch
query = trim(query or "")
local view_mode = spin_view.getSelectedItemPosition()
local sort_idx = spin_sort.getSelectedItemPosition() + 1
local sort_param = sort_options[sort_idx].param
local cty_code = selected_country_code
local identity = table.concat({view_mode, sort_idx, cty_code, currentCategory, query}, "\0")
if identity ~= browseKey or (browseSession and (browseSession.catalogue ~= community.stations or browseSession.api ~= active_api)) then
  browseKey, browsePage, browseSession = identity, 0, nil
end
local browsable = view_mode == 0
btn_category.setVisibility(browsable and View.VISIBLE or View.GONE)
btn_country.setVisibility(browsable and View.VISIBLE or View.GONE)
spin_sort.setVisibility(browsable and View.VISIBLE or View.GONE)
btn_refresh_shared.setVisibility(browsable and View.VISIBLE or View.GONE)
if browsable then
ll_context_actions.setVisibility(View.VISIBLE)
btn_clear_history.setVisibility(View.GONE)
btn_add_manual.setVisibility(View.GONE)
btn_clear_manual.setVisibility(View.GONE)
elseif view_mode == 2 then -- History
ll_context_actions.setVisibility(View.VISIBLE)
btn_clear_history.setVisibility(View.VISIBLE)
btn_add_manual.setVisibility(View.GONE)
btn_clear_manual.setVisibility(View.GONE)
elseif view_mode == 3 then -- Manual
ll_context_actions.setVisibility(View.VISIBLE)
btn_clear_history.setVisibility(View.GONE)
btn_add_manual.setVisibility(View.VISIBLE)
btn_clear_manual.setVisibility(View.VISIBLE)
else
ll_context_actions.setVisibility(View.GONE)
end
if view_mode == 1 then -- Favorites
local filtered = {}
for i, v in ipairs(favorites_list) do
if matchesSavedStation(v, query) then
table.insert(filtered, v)
end
end
toggleLoadingState(false)
renderList(pins.first(filtered), adapter, "Loaded " .. #filtered .. " favorite stations")
return
elseif view_mode == 2 then -- History
local filtered = {}
for i, v in ipairs(history_list) do
if matchesSavedStation(v, query) then
table.insert(filtered, v)
end
end
toggleLoadingState(false)
renderList(filtered, adapter, "Loaded " .. #filtered .. " stations from history")
return
elseif view_mode == 3 then -- Manual
local filtered = {}
for i, v in ipairs(manual_list) do
if query == "" or string.find(string.lower(v.name), string.lower(query), 1, true) then
table.insert(filtered, v)
end
end
toggleLoadingState(false)
renderList(filtered, adapter, "Loaded " .. #filtered .. " manual stations")
return
end
local session = browseSession
if not session or session.identity ~= identity then
  session = newBrowseSession(identity, query, cty_code, currentCategory, sort_idx)
  browseSession = session
end
-- Fetch small batches, but publish the whole 100-station page with one adapter notification.
-- A single station of lookahead tells us whether the next page really exists.
local function bounds(page)
  return page * STATIONS_PER_PAGE + 1, (page + 1) * STATIONS_PER_PAGE
end
local pageStart, pageEnd = bounds(browsePage)
local target = pageEnd + 1
local function display(incomplete)
  if session.done and pageStart > #session.combined and browsePage > 0 then
    browsePage = math.floor(math.max(0, #session.combined - 1) / STATIONS_PER_PAGE)
    pageStart, pageEnd = bounds(browsePage)
  end
  local result, navigation = {}, {}
  for i = pageStart, math.min(pageEnd, #session.combined) do result[#result + 1] = session.combined[i] end
  if browsePage > 0 then navigation[#navigation + 1] = {"Previous page", -1} end
  if #session.combined > pageEnd then
    navigation[#navigation + 1] = {"Next page", 1}
  elseif incomplete then
    navigation[#navigation + 1] = {"Continue loading", 0}
  end
  if #result == 0 then
    renderList({}, adapter, nil, navigation)
    local msg = "No matching stations."
    if incomplete then msg = "Still scanning for unique stations. Choose Continue loading."
    elseif not is_init_done then msg = "Connecting to Radio Browser..."
    elseif session.offline then msg = "Radio Browser unavailable. No matching saved shared stations."
    elseif community.busy or community.state == "never" then msg = "Checking shared stations..." end
    toggleLoadingState(true, msg, #navigation > 0)
  else
    toggleLoadingState(false)
    local msg = "Page " .. (browsePage + 1)
    msg = msg .. ", " .. #result .. " stations"
    if session.offline then msg = msg .. ". Radio Browser unavailable." end
    renderList(result, adapter, not quiet and msg or nil, navigation)
    if session.displayedPage ~= browsePage then lv_stations.setSelection(0) end
    session.displayedPage = browsePage
  end
end
local maxBatches, batchSize = 12, STATION_BATCH_SIZE
local function loadMore()
  if not radioDialogOpen or epoch ~= radioRequestEpoch then return end
  while #session.combined < target do
    local station = takeCombined(session)
    if not station then break end
    session.combined[#session.combined+1] = station
  end
  if #session.combined >= target or session.done then display(); return end
  local params = {"limit=" .. batchSize, "offset=" .. session.offset, sort_param, "hidebroken=true"}
  if cty_code ~= "ALL" then params[#params+1] = "countrycode=" .. cty_code end
  if currentCategory ~= "" then
    params[#params+1] = "tag=" .. URLEncoder.encode(currentCategory, "UTF-8")
    params[#params+1] = "tagExact=true"
  end
  if query ~= "" then params[#params+1] = "name=" .. URLEncoder.encode(query, "UTF-8") end
  local url = session.api .. "/stations/search?" .. table.concat(params, "&")
  local completed, timer = false, nil
  local function finish(code, content)
    if completed then return end
    completed = true
    radioHandler.removeCallbacks(timer)
    if not radioDialogOpen or epoch ~= radioRequestEpoch then return end
    local ok, rows = false, nil
    if code == 200 and type(content) == "string" and #content <= 2 * 1024 * 1024 and content:match("^%s*%[") then
      ok, rows = pcall(cjson.decode, content)
    end
    if not ok or type(rows) ~= "table" then
      session.done, session.offline = true, true
    else
      session.offset = session.offset + #rows
      session.done = #rows < batchSize or sort_idx == 6
      acceptLiveRows(session, rows)
    end
    loadMore()
  end
  if maxBatches <= 0 then
    -- Leave the cursor on this page if these batches were mostly duplicates.
    display(true)
    return
  end
  maxBatches = maxBatches - 1
  toggleLoadingState(true, "Loading stations...")
  timer = Runnable{run = function() finish(-1) end}
  radioHandler.postDelayed(timer, 8000)
  if not pcall(Http.get, url, finish) then finish(-1) end
end
loadMore()
end
local function showCountryDialog(main_adapter)
local cty_adapter = ArrayAdapter(this, android.R.layout.simple_list_item_1)
for i=1, #country_options do
cty_adapter.add(country_options[i].name)
end
local ctyLayout = {
LinearLayout,
orientation = "vertical",
layout_width = "fill",
layout_height = "fill",
padding = "10dp",
{EditText,
id = "edt_search_country",
hint = "Search country...",
layout_width = "fill",
layout_height = "wrap_content",
singleLine = true,
},
{ListView,
id = "lv_countries",
layout_width = "fill",
layout_height = "0dp",
layout_weight = 1,
adapter = cty_adapter,
},
{Button,
text = "Close",
layout_width = "fill",
layout_height = "wrap_content",
onClick = function() ctyDlg.dismiss() end
}
}
ctyDlg = LuaDialog(this)
ctyDlg.setView(loadlayout(ctyLayout))
ctyDlg.setTitle("Select Country")
local current_filtered_options = country_options
edt_search_country.addTextChangedListener(TextWatcher{
onTextChanged = function(text)
local query = tostring(text):lower()
cty_adapter.clear()
current_filtered_options = {}
for i=1, #country_options do
if string.find(country_options[i].name:lower(), query, 1, true) then
cty_adapter.add(country_options[i].name)
table.insert(current_filtered_options, country_options[i])
end
end
cty_adapter.notifyDataSetChanged()
end
})
lv_countries.setOnItemClickListener(AdapterView.OnItemClickListener{
onItemClick = function(parent, view, position, id)
local selected = current_filtered_options[position + 1]
selected_country_code = selected.code
selected_country_name = selected.name
btn_country.setText(selected.name)
editor.putString("country_code", selected.code).apply()
editor.putString("country_name", selected.name).apply()
ctyDlg.dismiss()
reloadData(main_adapter, edt_search.getText().toString())
end
})
ctyDlg.show()
end
local function findFastestServerAndStart(adapter)
local check_count = 0
local found = false
for i=1, #api_servers do
Http.get(api_servers[i] .. "/stats", function(code, content)
if found or not radioDialogOpen then return end
if code == 200 then
found = true
active_api = api_servers[i]
is_init_done = true
if spin_view.getSelectedItemPosition() == 0 then reloadData(adapter, edt_search.getText().toString()) end
end
check_count = check_count + 1
if check_count == #api_servers and not found then
active_api = "https://all.api.radio-browser.info/json"
is_init_done = true
if spin_view.getSelectedItemPosition() == 0 then reloadData(adapter, edt_search.getText().toString()) end
end
end)
end
end
local function updatePlayerStatus(text)
if player_status_tv then player_status_tv.setText(text) end
end
local function formatTimerText(seconds)
if seconds <= 0 then return "" end
local m = math.floor(seconds / 60)
local s = seconds % 60
return string.format("Sleep timer: %02d:%02d", m, s)
end
local function playStationInner(station, useSpoof)
releasePlayer()
updatePlayerStatus("Status: Loading " .. station.name .. "...")
if btn_play_pause then btn_play_pause.setText("Pause") end
player = MediaPlayer()
if useSpoof then
local headers = HashMap()
headers.put("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/114.0.0.0 Safari/537.36")
local success = pcall(function()
player.setDataSource(this, Uri.parse(station.url), headers)
end)
if not success then
return playStationInner(station, false)
end
else
player.setDataSource(station.url)
end
player.setOnPreparedListener(MediaPlayer.OnPreparedListener{
onPrepared = function(mp)
mp.start()
updatePlayerStatus("Status: Playing " .. station.name)
end
})
player.setOnErrorListener(MediaPlayer.OnErrorListener{
onError = function(mp, what, extra)
if useSpoof then
playStationInner(station, false)
else
updatePlayerStatus("Status: Connection error for this station!")
end
return true
end
})
player.prepareAsync()
end
local play_queue = {}
local function playStation(index)
if index < 1 or index > #play_queue then return end
current_station_index = index
local station = play_queue[index]
addToHistory(station)
playStationInner(station, true)
end
local function showTimerDialog()
local options = {"Timer off", "15 minutes", "30 minutes", "45 minutes", "60 minutes", "120 minutes"}
local timerAdapter = ArrayAdapter(this, android.R.layout.simple_list_item_1, options)
local timerLayout = {
LinearLayout,
orientation = "vertical",
layout_width = "fill",
layout_height = "wrap_content",
{ListView,
id = "lv_timer",
layout_width = "fill",
layout_height = "wrap_content",
adapter = timerAdapter
},
{Button,
text = "Close",
layout_width = "fill",
layout_height = "wrap_content",
onClick = function() timerDlg.dismiss() end
}
}
timerDlg = LuaDialog(this)
timerDlg.setView(loadlayout(timerLayout))
timerDlg.setTitle("Select sleep timer")
lv_timer.setOnItemClickListener(AdapterView.OnItemClickListener{
onItemClick = function(parent, view, position, id)
if position == 0 then
sleep_timer_seconds = 0
speakText("Sleep timer disabled")
elseif position == 1 then sleep_timer_seconds = 15 * 60
elseif position == 2 then sleep_timer_seconds = 30 * 60
elseif position == 3 then sleep_timer_seconds = 45 * 60
elseif position == 4 then sleep_timer_seconds = 60 * 60
elseif position == 5 then sleep_timer_seconds = 120 * 60
end
if position > 0 then
speakText("Sleep timer set for " .. options[position + 1])
end
if player_timer_tv then
player_timer_tv.setText(formatTimerText(sleep_timer_seconds))
end
timerDlg.dismiss()
end
})
timerDlg.show()
end
function pins.copy(text)
  local ok = pcall(function()
    this.getSystemService("clipboard").setPrimaryClip(ClipData.newPlainText("Station link", text))
  end)
  if not ok and service and service.copy then ok = pcall(function() service.copy(text) end) end
  return ok
end
function pins.say(message)
  Toast.makeText(this, message, Toast.LENGTH_SHORT).show()
  speakText(message)
end
function pins.menu(station, adapter, view_mode, search)
  local labels, actions = {}, {}
  local function add(label, action)
    labels[#labels + 1] = label
    actions[#actions + 1] = action
  end
  local function reload()
    reloadData(adapter, search.getText().toString())
  end
  add(isFavorite(station.url) and "Remove from favorites" or "Add to favorites", function()
    local i = isFavorite(station.url)
    if i then table.remove(favorites_list, i) else table.insert(favorites_list, station) end
    saveFavorites()
    pins.say((i and "Removed from favorites: " or "Added to favorites: ") .. station.name)
    if view_mode == 1 then reload() end
  end)
  add(pins.index(station.url) and "Unpin station" or "Pin station", function()
    local pinned = pins.toggle(station)
    pins.say((pinned and "Pinned to the top: " or "Unpinned: ") .. station.name)
    browseSession, browsePage = nil, 0
    reload()
  end)
  add("Copy station link", function()
    pins.say(pins.copy(station.url) and "Station link copied" or "Could not copy the link")
  end)
  if view_mode == 2 then
    add("Remove from history", function()
      for i, v in ipairs(history_list) do
        if v.url == station.url then table.remove(history_list, i); break end
      end
      saveHistory()
      pins.say("Removed from history: " .. station.name)
      reload()
    end)
  elseif view_mode == 3 then
    add("Remove station", function()
      for i, v in ipairs(manual_list) do
        if v.url == station.url then table.remove(manual_list, i); break end
      end
      saveManual()
      for i = #history_list, 1, -1 do
        if history_list[i].url == station.url then table.remove(history_list, i) end
      end
      saveHistory()
      if pins.index(station.url) then pins.toggle(station) end
      pins.say("Removed manual station " .. station.name)
      reload()
    end)
  else
    add("Copy name and link", function()
      pins.say(pins.copy(station.name .. "\n" .. station.url) and "Name and link copied" or "Could not copy")
    end)
  end
  local menuAdapter = ArrayAdapter(this, android.R.layout.simple_list_item_1, labels)
  local fields = {}
  local dialog = LuaDialog(this)
  dialog.setView(loadlayout({
    LinearLayout, orientation = "vertical", layout_width = "fill", layout_height = "wrap_content",
    {ListView, id = "lv_menu", layout_width = "fill", layout_height = "wrap_content", adapter = menuAdapter},
    {Button, id = "btn_menu_close", text = "Close", layout_width = "fill", layout_height = "wrap_content"},
  }, fields))
  dialog.setTitle(station.name)
  fields.btn_menu_close.setOnClickListener(View.OnClickListener{onClick = function() dialog.dismiss() end})
  fields.lv_menu.setOnItemClickListener(AdapterView.OnItemClickListener{
    onItemClick = function(parent, view, position, id)
      dialog.dismiss()
      local action = actions[position + 1]
      if action then action() end
    end
  })
  dialog.show()
end
local function showPlayerDialog()
play_queue = station_list
local playerLayout = {
LinearLayout,
orientation = "vertical",
layout_width = "fill",
layout_height = "wrap_content",
padding = "16dp",
{TextView,
id = "tv_status",
text = "Status: Loading...",
textSize = "16sp",
layout_width = "fill",
layout_height = "wrap_content",
layout_marginBottom = "10dp",
},
{TextView,
id = "tv_timer_status",
text = formatTimerText(sleep_timer_seconds),
textSize = "14sp",
textColor = "#FF0000",
layout_width = "fill",
layout_height = "wrap_content",
layout_marginBottom = "20dp",
},
{LinearLayout,
orientation = "horizontal",
layout_width = "fill",
layout_height = "wrap_content",
gravity = "center",
{Button, text = "Previous", onClick = function() if current_station_index > 1 then playStation(current_station_index - 1) end end},
{Button, id = "btn_toggle", text = "Pause", onClick = function()
if player then
if player.isPlaying() then
player.pause()
btn_play_pause.setText("Play")
updatePlayerStatus("Status: Paused")
else
player.start()
btn_play_pause.setText("Pause")
updatePlayerStatus("Status: Playing")
end
end
end},
{Button, text = "Next", onClick = function() if current_station_index < #play_queue then playStation(current_station_index + 1) end end}
},
{LinearLayout,
orientation = "horizontal",
layout_width = "fill",
layout_height = "wrap_content",
layout_marginTop = "10dp",
{Button, text = "Timer", layout_weight = 1, onClick = function() showTimerDialog() end},
{Button, text = "Close", layout_weight = 1, onClick = function() playerDlg.dismiss() end}
}
}
playerDlg = LuaDialog(this)
playerDlg.setView(loadlayout(playerLayout))
playerDlg.setTitle("Radio Player")
player_status_tv = tv_status
player_timer_tv = tv_timer_status
btn_play_pause = btn_toggle
playerDlg.setOnDismissListener(DialogInterface.OnDismissListener{
onDismiss = function(dialog)
player_timer_tv = nil
player_status_tv = nil
btn_play_pause = nil
play_queue = {}
releasePlayer()
end
})
playerDlg.show()
playStation(current_station_index)
end
function showThinhDialog()
loadFavorites()
pins.load()
loadHistory()
loadManual()
local refreshShared
local searchHandler, searchRunnable = Handler(), nil
selected_country_code = prefs.getString("country_code", "ALL")
selected_country_name = prefs.getString("country_name", "All")
local adapter = ArrayAdapter(this, android.R.layout.simple_list_item_1)
local view_mode_items = {"Online Stations", "Favorite Radios", "Listening History", "Add Manual Radio"}
local sort_mode_items = {}
for i=1, #sort_options do table.insert(sort_mode_items, sort_options[i].name) end
local adapter_view_mode = ArrayAdapter(this, android.R.layout.simple_spinner_item, view_mode_items)
adapter_view_mode.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
local adapter_sort = ArrayAdapter(this, android.R.layout.simple_spinner_item, sort_mode_items)
adapter_sort.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
local thinhLayout = {
LinearLayout,
orientation = LinearLayout.VERTICAL,
layout_width = "fill",
layout_height = "fill",
{LinearLayout,
orientation = "horizontal",
layout_width = "fill",
layout_height = "wrap_content",
{Spinner, id = "spin_view", layout_weight = 1, adapter = adapter_view_mode},
{Spinner, id = "spin_sort", layout_weight = 1, adapter = adapter_sort},
{Button, id = "btn_country", text = "Country: " .. selected_country_name, layout_weight = 1, onClick = function() showCountryDialog(adapter) end}
},
{Button, id = "btn_category", text = "All categories", layout_width = "fill", layout_height = "wrap_content",
onClick = function() showCategoryDialog(adapter) end
},
{EditText,
id = "edt_search",
hint = "Search...",
layout_width = "fill",
layout_height = "wrap_content",
layout_marginTop = "5dp",
},
{LinearLayout,
id = "ll_context_actions",
orientation = "horizontal",
layout_width = "fill",
layout_height = "wrap_content",
visibility = "gone",
{Button,
id = "btn_clear_history",
text = "Clear history",
layout_width = "0dp",
layout_height = "wrap_content",
layout_weight = 1,
visibility = "gone",
onClick = function()
history_list = {}
saveHistory()
speakText("Cleared all listening history")
reloadData(adapter, edt_search.getText().toString())
end},
{Button,
id = "btn_add_manual",
text = "Add station",
layout_width = "0dp",
layout_height = "wrap_content",
layout_weight = 1,
visibility = "gone",
onClick = function() showAddManualDialog(adapter) end},
{Button,
id = "btn_clear_manual",
text = "Clear all",
layout_width = "0dp",
layout_height = "wrap_content",
layout_weight = 1,
visibility = "gone",
onClick = function()
local removed_urls = {}
for i, v in ipairs(manual_list) do removed_urls[v.url] = true end
manual_list = {}
saveManual()
local history_changed = false
for i = #history_list, 1, -1 do
if removed_urls[history_list[i].url] then
table.remove(history_list, i)
history_changed = true
end
end
if history_changed then saveHistory() end
speakText("Cleared all manual stations")
reloadData(adapter, edt_search.getText().toString())
end},
{Button, id = "btn_refresh_shared", text = "Refresh shared list",
layout_width = "0dp", layout_height = "wrap_content", layout_weight = 1, visibility = "gone",
onClick = function()
  browseSession, browsePage = nil, 0
  reloadData(adapter, edt_search.getText().toString())
  if refreshShared then refreshShared(true) end
end}
},
{TextView,
id = "tv_loading",
text = "Initializing...",
textSize = "15sp",
gravity = "center",
layout_width = "fill",
layout_height = "0dp",
layout_weight = 1,
visibility = "gone",
},
{ListView,
id = "lv_stations",
layout_width = "fill",
layout_height = "0dp",
layout_weight = 1,
adapter = adapter,
},
{LinearLayout,
orientation = "horizontal",
layout_width = "fill",
layout_height = "wrap_content",
{Button, text = "Check updates", layout_width = "0dp", layout_height = "wrap_content", layout_weight = 1,
onClick = function() checkRadioUpdate(true) end},
{Button,
text = "Close",
layout_width = "0dp",
layout_height = "wrap_content",
layout_weight = 1,
onClick = function()
thinhdlg.dismiss()
end}
}
}
thinhdlg = LuaDialog(this)
thinhdlg.setView(loadlayout(thinhLayout))
thinhdlg.setTitle("Online Radio Player " .. RELEASE_VERSION)
local savedMode = prefs.getInt("view_mode", 0)
if savedMode < 0 or savedMode > 3 then
  savedMode = 0 -- Migrate the former Community Stations selection.
  editor.putInt("view_mode", savedMode).apply()
end
spin_view.setSelection(savedMode)
spin_sort.setSelection(prefs.getInt("sort_mode", 3))
spin_view.setOnItemSelectedListener(AdapterView.OnItemSelectedListener{
onItemSelected = function(parent, view, position, id)
editor.putInt("view_mode", position).apply()
currentCategory = ""
btn_category.setText("All categories")
reloadData(adapter, edt_search.getText().toString())
end
})
spin_sort.setOnItemSelectedListener(AdapterView.OnItemSelectedListener{
onItemSelected = function(parent, view, position, id)
editor.putInt("sort_mode", position).apply()
reloadData(adapter, edt_search.getText().toString())
end
})
lv_stations.setOnItemClickListener(AdapterView.OnItemClickListener{
onItemClick = function(parent, view, position, id)
if not station_list[position + 1] then
  local action = navRows[position + 1 - #station_list]
  if action then
    browsePage = math.max(0, browsePage + action[2])
    reloadData(adapter, edt_search.getText().toString())
  end
  return
end
current_station_index = position + 1
showPlayerDialog()
end
})
lv_stations.setOnItemLongClickListener(AdapterView.OnItemLongClickListener{
onItemLongClick = function(parent, view, position, id)
local station = station_list[position + 1]
if not station then return false end
pins.menu(station, adapter, spin_view.getSelectedItemPosition(), edt_search)
return true
end
})
thinhdlg.setOnDismissListener(DialogInterface.OnDismissListener{
onDismiss = function(dialog)
  radioDialogOpen = false
  if searchRunnable then searchHandler.removeCallbacks(searchRunnable) end
  if communityTick then radioHandler.removeCallbacks(communityTick) end
  if updateTick then radioHandler.removeCallbacks(updateTick) end
  if updateDialog then updateDialog.dismiss() end
  if sleepTimerRunnable then sleepTimerHandler.removeCallbacks(sleepTimerRunnable) end
  releasePlayer()
end
})
radioDialogOpen = true
thinhdlg.show()
refreshShared = startCommunity{adapter = adapter}
reloadData(adapter, edt_search.getText().toString())
if RADIO_ROOT then
  updateTick = Runnable{run = function() checkRadioUpdate(false) end}
  radioHandler.postDelayed(updateTick, 3000)
end
local function onInputChanged()
if searchRunnable ~= nil then searchHandler.removeCallbacks(searchRunnable) end
local query = edt_search.getText().toString()
searchRunnable = Runnable{
run = function()
reloadData(adapter, query)
end
}
searchHandler.postDelayed(searchRunnable, 1000)
end
edt_search.addTextChangedListener(TextWatcher{onTextChanged = onInputChanged})
findFastestServerAndStart(adapter)
end
sleepTimerRunnable = Runnable{
run = function()
if sleep_timer_seconds > 0 then
sleep_timer_seconds = sleep_timer_seconds - 1
if player_timer_tv then
player_timer_tv.setText(formatTimerText(sleep_timer_seconds))
end
if sleep_timer_seconds == 0 then
releasePlayer()
if playerDlg and playerDlg.isShowing() then
playerDlg.dismiss()
end
if thinhdlg and thinhdlg.isShowing() then
thinhdlg.dismiss()
end
speakText("Sleep timer reached, automatically turning off Radio")
end
end
if radioDialogOpen then sleepTimerHandler.postDelayed(sleepTimerRunnable, 1000) end
end
}
sleepTimerHandler.postDelayed(sleepTimerRunnable, 1000)
showThinhDialog()