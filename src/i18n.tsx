import { createContext, useContext, useState, type ReactNode } from 'react'

export type Lang = 'en' | 'hi'

const STR = {
  appName: { en: 'SafeStay Sikar', hi: 'सेफ़स्टे सीकर' },
  heroTitle: { en: 'Find a safe hostel near your coaching', hi: 'अपनी कोचिंग के पास सुरक्षित हॉस्टल खोजें' },
  area: { en: 'Coaching area', hi: 'कोचिंग का इलाका' },
  hostelFor: { en: 'Hostel for', hi: 'हॉस्टल किसके लिए' },
  girls: { en: 'Girl', hi: 'लड़की' },
  boys: { en: 'Boy', hi: 'लड़का' },
  mustHave: { en: 'Must have', hi: 'ज़रूरी सुविधाएं' },
  maxBudget: { en: 'Max budget per month', hi: 'महीने का अधिकतम बजट' },
  any: { en: 'Any', hi: 'कोई भी' },
  show: { en: 'Show hostels', hi: 'हॉस्टल दिखाएं' },
  trust: {
    en: 'Our team visits every hostel. Parents see the warden, the CCTV, the in-time and the road outside before they decide.',
    hi: 'हमारी टीम हर हॉस्टल खुद जाकर देखती है। माता-पिता वार्डन, CCTV, आने का समय और बाहर की सड़क देखकर फ़ैसला करते हैं।',
  },
  f_femaleWarden: { en: 'Female warden', hi: 'महिला वार्डन' },
  f_cctv: { en: 'CCTV', hi: 'CCTV' },
  f_mess: { en: 'Mess food', hi: 'मेस खाना' },
  f_walk10: { en: 'Within 10 min walk', hi: '10 मिनट पैदल' },
  f_biometric: { en: 'Biometric gate', hi: 'बायोमेट्रिक गेट' },
  f_verified: { en: 'Verified by our team', hi: 'हमारी टीम से जांचा' },
  girlsHostels: { en: "girls' hostels near", hi: 'गर्ल्स हॉस्टल, पास में:' },
  boysHostels: { en: "boys' hostels near", hi: 'बॉयज़ हॉस्टल, पास में:' },
  sorted: { en: 'Sorted by safety, then walking time', hi: 'सुरक्षा, फिर पैदल दूरी के क्रम में' },
  sample: { en: 'Sample data for testing', hi: 'परीक्षण के लिए नमूना डेटा' },
  none: { en: 'No hostel matches all your must-haves. Try removing one.', hi: 'कोई हॉस्टल सभी शर्तें पूरी नहीं करता। एक शर्त हटाकर देखें।' },
  comingSoon: { en: 'Our team is visiting and verifying hostels now. Check back soon.', hi: 'हमारी टीम अभी हॉस्टल जांच रही है। जल्द ही फिर देखें।' },
  safety: { en: 'Safety', hi: 'सुरक्षा' },
  walk: { en: 'walk to class', hi: 'पैदल कक्षा तक' },
  perMonth: { en: '/month', hi: '/माह' },
  bedsLeft: { en: 'beds free', hi: 'बेड खाली' },
  verified: { en: 'Verified', hi: 'जांचा गया' },
  notVerified: { en: 'Not yet verified', hi: 'अभी जांचा नहीं' },
  safetyCheck: { en: 'Safety check', hi: 'सुरक्षा जांच' },
  location: { en: 'Location and connectivity', hi: 'जगह और पहुंच' },
  toCoaching: { en: 'To', hi: 'तक' },
  mainRoad: { en: 'Main road', hi: 'मुख्य सड़क' },
  yes: { en: 'Yes', hi: 'हां' },
  no: { en: 'No', hi: 'नहीं' },
  hospital: { en: 'Nearest hospital', hi: 'नज़दीकी अस्पताल' },
  police: { en: 'Police station', hi: 'पुलिस थाना' },
  notChecked: { en: 'Not checked yet', hi: 'अभी जांचा नहीं' },
  amenities: { en: 'Facilities', hi: 'सुविधाएं' },
  share: { en: 'Share with parent', hi: 'माता-पिता को भेजें' },
  bookVisit: { en: 'Book a visit', hi: 'देखने आएं' },
  save: { en: 'Save', hi: 'सेव करें' },
  saved: { en: 'Saved', hi: 'सेव है' },
  yourName: { en: 'Your name', hi: 'आपका नाम' },
  phone: { en: 'Mobile number', hi: 'मोबाइल नंबर' },
  date: { en: 'Visit date', hi: 'आने की तारीख' },
  iAm: { en: 'I am', hi: 'मैं हूं' },
  student: { en: 'Student', hi: 'छात्र/छात्रा' },
  parent: { en: 'Parent', hi: 'माता-पिता' },
  send: { en: 'Send request', hi: 'अनुरोध भेजें' },
  cancel: { en: 'Cancel', hi: 'रद्द करें' },
  visitSent: { en: 'Request sent. We will call you to confirm the visit.', hi: 'अनुरोध भेजा गया। हम आपको कॉल करके पुष्टि करेंगे।' },
  tabSearch: { en: 'Search', hi: 'खोजें' },
  tabParents: { en: 'Parents', hi: 'माता-पिता' },
  tabOwners: { en: 'List hostel', hi: 'हॉस्टल जोड़ें' },
  parentsTitle: { en: 'For parents', hi: 'माता-पिता के लिए' },
  savedCompare: { en: 'Your saved hostels', hi: 'आपके सेव किए हॉस्टल' },
  noSaved: { en: 'Save hostels from the search to compare them here.', hi: 'तुलना के लिए खोज से हॉस्टल सेव करें।' },
  visitChecklist: { en: 'What to check when you visit', hi: 'देखने जाएं तो क्या जांचें' },
  ownerTitle: { en: 'List your hostel for free', hi: 'अपना हॉस्टल मुफ़्त में जोड़ें' },
  ownerSub: {
    en: 'Our team will visit, check safety and add your hostel. Verified hostels show first to parents.',
    hi: 'हमारी टीम आकर सुरक्षा जांचेगी और हॉस्टल जोड़ेगी। जांचे गए हॉस्टल माता-पिता को पहले दिखते हैं।',
  },
  ownerName: { en: 'Owner name', hi: 'मालिक का नाम' },
  hostelName: { en: 'Hostel name', hi: 'हॉस्टल का नाम' },
  beds: { en: 'Total beds', hi: 'कुल बेड' },
  notes: { en: 'Anything else (address, facilities)', hi: 'और जानकारी (पता, सुविधाएं)' },
  ownerSent: { en: 'Thank you. We will call you within 2 days to plan a visit.', hi: 'धन्यवाद। हम 2 दिन में कॉल करके आने का समय तय करेंगे।' },
  error: { en: 'Something went wrong. Please try again.', hi: 'कुछ गड़बड़ हुई। फिर से कोशिश करें।' },
  back: { en: 'Back', hi: 'वापस' },
  min: { en: 'min', hi: 'मिनट' },
} as const

export type Key = keyof typeof STR

const Ctx = createContext<{ lang: Lang; setLang: (l: Lang) => void; t: (k: Key) => string }>({
  lang: 'en', setLang: () => {}, t: (k) => STR[k].en,
})

export function LangProvider({ children }: { children: ReactNode }) {
  const [lang, setLangState] = useState<Lang>((localStorage.getItem('safestay:lang') as Lang) || 'en')
  const setLang = (l: Lang) => { localStorage.setItem('safestay:lang', l); setLangState(l) }
  const t = (k: Key) => STR[k][lang]
  return <Ctx.Provider value={{ lang, setLang, t }}>{children}</Ctx.Provider>
}

// eslint-disable-next-line react-refresh/only-export-components
export const useT = () => useContext(Ctx)
