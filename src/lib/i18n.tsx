import { createContext, useContext, useState, type ReactNode } from 'react'

export type Lang = 'en' | 'hi'

// English text is the key. Missing Hindi falls back to English.
const HI: Record<string, string> = {
  'Home': 'होम', 'Search': 'खोजें', 'Saved': 'सेव', 'Bookings': 'बुकिंग', 'Profile': 'प्रोफ़ाइल',
  'Dashboard': 'डैशबोर्ड', 'My properties': 'मेरी प्रॉपर्टी', 'Enquiries': 'पूछताछ',
  'Find Your Space in Sikar.': 'सीकर में अपनी जगह खोजें।',
  'Search hostels, rooms, PGs...': 'हॉस्टल, रूम, पीजी खोजें...',
  'Boys Hostel': 'बॉयज़ हॉस्टल', 'Girls Hostel': 'गर्ल्स हॉस्टल', 'PG': 'पीजी', 'Single Room': 'सिंगल रूम',
  'Double Sharing': 'डबल शेयरिंग', 'Flats': 'फ़्लैट', '1BHK': '1BHK', '2BHK': '2BHK',
  'Food Available': 'खाना उपलब्ध', 'AC Rooms': 'एसी रूम', 'Near Coaching': 'कोचिंग के पास',
  'Find accommodation near your coaching': 'अपनी कोचिंग के पास रहने की जगह खोजें',
  'Safe stays for girls': 'लड़कियों के लिए सुरक्षित आवास',
  'Girls-only places with CCTV and a warden on site, close to main roads and coaching.': 'सीसीटीवी और वार्डन वाले केवल-लड़कियों के आवास, मुख्य सड़क और कोचिंग के पास।',
  'Find a room under my budget': 'मेरे बजट में कमरा खोजें',
  'Popular hostels in Sikar': 'सीकर के लोकप्रिय हॉस्टल', 'Recommended for you': 'आपके लिए सुझाव',
  'Budget-friendly rooms': 'बजट के कमरे', 'Near coaching institutes': 'कोचिंग संस्थानों के पास',
  'Recently added': 'हाल ही में जोड़े गए', 'Girls hostels': 'गर्ल्स हॉस्टल', 'Boys hostels': 'बॉयज़ हॉस्टल',
  'Verified properties': 'सत्यापित प्रॉपर्टी', 'Featured': 'फ़ीचर्ड', 'Explore popular locations': 'लोकप्रिय इलाके',
  'View details': 'विवरण देखें', 'Verified': 'सत्यापित', 'Available': 'उपलब्ध', 'Full': 'भरा हुआ',
  'per month': 'प्रति माह', 'Filters': 'फ़िल्टर', 'Sort': 'क्रम', 'Clear all': 'सब हटाएं', 'Show results': 'परिणाम दिखाएं',
  'Call owner': 'मालिक को कॉल करें', 'WhatsApp owner': 'व्हाट्सऐप करें', 'View contact number': 'नंबर देखें',
  'Schedule a visit': 'देखने का समय तय करें', 'Request booking': 'बुकिंग अनुरोध',
  'Log in': 'लॉग इन', 'Log out': 'लॉग आउट', 'Continue': 'आगे बढ़ें', 'Skip': 'छोड़ें', 'Next': 'आगे', 'Get started': 'शुरू करें',
  'Notifications': 'सूचनाएं', 'Language': 'भाषा', 'Rent': 'किराया', 'Deposit': 'जमा राशि', 'Facilities': 'सुविधाएं',
  'House rules': 'नियम', 'Location': 'लोकेशन', 'Reviews': 'समीक्षाएं', 'Similar properties': 'मिलती-जुलती प्रॉपर्टी',
  'Stay safe while renting': 'किराये पर लेते समय सुरक्षित रहें', 'Report listing': 'लिस्टिंग की शिकायत करें',
  'Demo listing': 'डेमो लिस्टिंग', 'Sample picture': 'नमूना चित्र',
}

const Ctx = createContext<{ lang: Lang; setLang: (l: Lang) => void; t: (s: string) => string }>({ lang: 'en', setLang: () => {}, t: (s) => s })

export function LangProvider({ children }: { children: ReactNode }) {
  const [lang, set] = useState<Lang>(() => (localStorage.getItem('ss:lang') as Lang) || 'en')
  const setLang = (l: Lang) => { localStorage.setItem('ss:lang', l); document.documentElement.lang = l; set(l) }
  const t = (s: string) => (lang === 'hi' ? HI[s] ?? s : s)
  return <Ctx.Provider value={{ lang, setLang, t }}>{children}</Ctx.Provider>
}

// eslint-disable-next-line react-refresh/only-export-components
export const useT = () => useContext(Ctx)
