import Foundation

/// Original Darija smile lines, ported from Android v11.
/// Male pool: batal / bro / sadi9i only. Female pool: soft azwina / alfonon.
/// Shuffle-bag rotation per category and gender: every line appears once
/// before any repeat, state persisted in UserDefaults.
enum DarijaCategory: String { case med, countdown, praise, stock }

enum Darija {
    static let medMale: [String] = [
        "Yallah batal, wa9t dwa w nta 9adha",
        "Ma3likch bro, khod hadi w kamel nharek b 9owa",
        "Hana 3la sadi9i ghayakhd dwah, respect",
        "Guess who's on time for his medicine today .... batal",
        "Wa9t dwa wsel bro, ma kayn la taakhir la a3dar",
        "Khodha w kamel batal, 30 secondes w salina",
        "Sadi9i, sa7tek ma katstennach, khod dwa dialek daba",
        "Bro, discipline hiya sirr, w hadi khatwa okhra",
        "Yallah batal, kass lma w had l7abba w nhar ykemmel",
        "Ma3likch sadi9i, hadi ghir wa7da w twelli libre",
        "Guess who's building discipline one dose at a time .... bro",
        "Batal ma kaynsach sa7to, khodha f wa9tha",
        "Bro, sa7a hiya rras mal, w batal kay7afed 3la rras mal",
        "Sadi9i, kol prise khatwa l9oddam, ma tw9efch",
        "Yallah bro, khodha b hdo2 w rje3 l nharek b 9owa",
        "Batal kay3ref belli lwa9t howa sirr, w lwa9t wsel",
        "Ma tfekerch bzaf bro, khodha w kamel tri9ek",
        "Sadi9i, dwa dialek kaytsennak, jawbo b7al batal",
        "Guess who showed up for himself today .... batal",
        "Bro, ma kayn la stress la drama, ghir dwa w lma w discipline",
        "Yallah sadi9i, prise wa7da w nhar ydoz 3la khir",
        "Batal kaykhdem 3la rasso kol nhar, w lyoum tani",
        "Ma3likch bro, ana nfekrek w nta dir l geste",
        "Sadi9i, ghadda ghadi tchker rasek 3la had lwa7da",
        "Guess who's close to being done for today .... kamel batal",
        "Bro, kol nhar katakhodha f wa9tha, jismek kaygoul lik merci",
        "Yallah batal, khodha w khalli lba9i 3la lwa9t",
        "Sadi9i ma kaykhallich sa7to f liste d attente",
        "Bro, hadi machi ghir 7abba, hadi discipline dial batal",
        "Ma3likch batal, khodha w kamel b ra7a",
        "Guess who remembered without anyone telling him .... sadi9i",
        "Yallah bro, sa7tek katstahl had jouj d9aye9",
        "Batal, khod nafas, khod dwa dialek, w kamel b thabat",
        "Sadi9i, dwa dialek w nta team, w team ma kaykhsserch",
        "Bro, wa9t dwa ma kaytsennach, w batal ma kaytakhirch",
        "Yallah batal, wa7da w rje3 l dakchi li katbghi",
        "Ma3likch sadi9i, had lprise sgira walakin lfar9 kbir",
        "Guess who is the main character today .... batal",
        "Bro, sa7a ma katjich b sedfa, katji b discipline",
        "Sadi9i, khodha b7al batal w kamel nharek mertah",
        "Yallah bro, lyoum tani ghadi tkon f lwa9t",
        "Batal kay7tarem wa9to w sa7to, khod dwa dialek",
        "Ma3likch bro, ghir hadi w salina l7ikaya",
        "Sadi9i, kol prise victoire, w nta katrebah nhar b nhar",
        "Guess who's on a strong streak .... batal",
        "Bro, khodha daba w khalli ghadda ychker lyoum",
        "Yallah batal, thabat dialek howa 9owtek",
        "Sadi9i, ma kayn hata sabab bach t2ajel sa7tek",
        "Bro, bsa7a w lhna, khod hada w kamel b 9owa",
        "Batal, salina had lwa9t b discipline w respect"
    ]
    static let countdownMale: [String] = [
        "T7lila 9erbat batal, w nta wajed b7al dima",
        "Ma3likch bro, t7lila ghir etape w ghadi tdoz",
        "Hana 3la sadi9i ghadi ydoz t7lila b thabat",
        "Guess who's counting down like a pro .... batal",
        "Batal ma kaykhafch men t7lila, kaywajeh w ykemmel",
        "Bro, ghir chwiya dial dam w bzaf dial ra7a men be3d",
        "Sadi9i, countdown kayn9es w nta a9wa men lkhawf",
        "Yallah batal, nhar b nhar w ghadi nwslo b hdo2",
        "Ma3likch bro, ana m3ak f countdown ligne b ligne",
        "Sadi9i, t7lila tsawira sgira 3la sa7tek, machi imti7an",
        "Guess who's almost there .... kamel batal",
        "Bro, sa7a hiya rras mal w t7lila hiya l inventaire dialha",
        "Batal kayhtem b sa7to bla drama, respect sadi9i",
        "Ma tfekerch bzaf bro, lyoum nhar 3adi w ana m3ak",
        "Sadi9i, ba9i chwiya w tgoul salit w thannit",
        "Yallah batal, countdown ma kaytsennach walakin nta wajed lih",
        "Bro, kol nhar kaydoz b salam w nhar t7lila tani",
        "Sadi9i, t7lila machi 3adou, hiya dalil 3la sa7tek",
        "Guess who is not scared of a little lab visit .... batal",
        "Batal, ghir wa9fa sgira f labo w rje3 l hayatak",
        "Ma3likch bro, nhar t7lila ghadi ydoz khfif",
        "Sadi9i, ma kayn la note la stress, ghir jawab w ra7a",
        "Yallah batal, jismek ghadi ygoul lik merci 3la l ihtimam",
        "Bro, countdown sghir w lhamas dialek kbir",
        "Sadi9i, t7lila rendez-vous m3a sa7tek, w nta 9adha",
        "Guess who's taking care of business .... batal",
        "Batal, ba9i ayam 9lal w twelli hadi ghir dikra",
        "Ma3likch bro, nta a9rab l ra7a men lkhawf",
        "Sadi9i, kol rappel ghir rappel, w nta dayr li 3lik",
        "Yallah batal, ma tkhallish lkhawf ykber 3lik",
        "Bro, ghir dam sghir w jawab kbir, hadi hiya t7lila",
        "Sadi9i, sa7tek katstahl had lwa9t sghir",
        "Guess who's ready, steady, almost done .... batal",
        "Batal, 3ich lyoum w khalli ghadda 3la lwa9t",
        "Ma3likch bro, t7lila ghadi t3awnek tfhem jismek",
        "Sadi9i, countdown kayn9es w thabat kaytzad",
        "Yallah batal, wa9ef m3a sa7tek nhar b nhar",
        "Bro, nta 9adha w ana 3arefha men lwel",
        "Sadi9i, ghadi tdoz w trje3 mertah, b7al batal",
        "Guess who's going to be relieved very soon .... bro",
        "Batal, ma kayn hata haja tkhawfek, nta dayr li 3lik",
        "Ma3likch sadi9i, ana nfekrek kol nhar w nta kamel b thabat",
        "Bro, t7lila etape sgira f tri9 sa7a kbira",
        "Sadi9i, bsa7a w lhna men daba, ghadi tdoz b salam",
        "Yallah batal, countdown 9arreb ytsala w nta wajed"
    ]
    static let praiseMale: [String] = [
        "Bravo batal, prise tsajlat w nhar ykemmel",
        "Hana 3la sadi9i khda dwah, respect bro",
        "Guess who did it again .... batal",
        "Ma3likch bro, saliti b discipline w thabat",
        "Bsa7a w lhna batal, prise wslat l blastha",
        "Sadi9i ma kaynsach rasso, bravo 3lik",
        "Kol prise victoire bro, w lyoum rba7ti",
        "Batal, thabat howa sirr sa7a",
        "Merci bro 7it ma nsitich rasek lyoum",
        "Prise tsajlat sadi9i, w ana fakhor bik",
        "Yallah batal, salina hadi w lba9i dial nhar dialek",
        "Bravo bro, ghadda ghadi tchker rasek",
        "Geste sghir, far9 kbir, kamel hakda batal",
        "Hana 3la sadi9i dayr li 3lih w zayed",
        "Safii bro, dwa khda blassto w nta khdit ra7tek",
        "Guess who's on a streak .... batal",
        "Mzyan bzaf sadi9i, discipline hiya hadi",
        "Prise confirmee bro, w thabat howa l bonus",
        "Bravo batal, la taakhir la nissyan lyoum",
        "Sadi9i kayjawb sa7to b l ihtimam, respect",
        "Hakda kaytsala wa9t dwa bro, b hdo2 w 9owa",
        "Nta 9adha batal w bentiha lyoum tani",
        "Prise tsajlat f daftar sa7a bro, w daftar kaykber",
        "Bsa7tek sadi9i, daba kamel nhar w nta mertah",
        "Guess who's the main character .... batal"
    ]
    static let stockMale: [String] = [
        "Guess who's close to finish his medicine .... matnsach recharge batal",
        "9arreb ytsala dwa bro, wa9t recharge 9bel ma ykhlas",
        "Hana 3la sadi9i 9arreb ykammel dwah, zid stock",
        "Ma3likch batal, ghir matnsach tjib dwa jdid",
        "Stock kayn9es bro, pharmacie kattsennak",
        "Guess who's almost out of medicine .... recharge time batal",
        "Wa sadi9i, ba9i chwiya w ytsala, dir recharge daba",
        "Batal, dwa dialek 9arreb ysali, jib recharge w kamel",
        "Sadi9i kayfekker 9bel ma ykhlas stock, respect bro",
        "Ma tkhallihch ytsala batal, recharge w kamel b ra7a",
        "Stock sghir daba bro, wa9t tzid w tthanna",
        "Guess who needs a refill soon .... batal, w ana nfekrek"
    ]
    static let medFemale: [String] = [
        "Yallah azwina, dwa dialek kaytsennak w dayr lik l3in",
        "Hana 3la chkon ghayakhd dwah daba, b sourire w bla stress",
        "Ma3likch alfonon, ylh khodi hada w kamli nharek",
        "Guess who's on time for her medicine today .... nti azwina",
        "Wa lwa9t wsel azwina, w dwa dialek kaygoul lik ana hna",
        "Khudiha b hdo2, 30 secondes w rje3i l film dialek",
        "Hana 3la li ma katnsach sa7etha, yallah wa7da azwina",
        "Dwa dialek sghir, walakin lhamas dialo kbir, jawbih",
        "Ma kayn la taakhir la walo, ghir nti w kass lma w had l7abba",
        "Yallah lfannana, lartiste kathtem b sa7etha tani",
        "Sa7a hiya rras mal azwina, w nti ma katdayye3ich rras mal",
        "Guess who remembered without anyone telling her .... bravo men daba",
        "Hana 3la chkon dayra rendez-vous m3a sa7etha, khudiha w kamli",
        "Dwa dialek ma kaybghich ytsenna, kaybghi ychoufek mzyana",
        "Wa azwina, ghir wa7da w twelli libre, sahla 3lik",
        "Kol prise khatwa, w nti ghadya b khatwat thabtin",
        "Ma tfekrich bzaf, khudiha w khalli lba9i 3la lwa9t",
        "Hana 3la lfannana li kat3ref imta tkhdem w imta terta7",
        "Dwa dialek dayr lik clin d oeil, ma tkhallihch ytsenna azwina",
        "Yallah azwina, sba7 wla 3chiya, sa7tek dima 3ndha wa9tha",
        "Guess who's building good habits one pill at a time ....",
        "Khudi nafas, khudi dwa dialek, w sourire sghir l rasek",
        "Hana 3la chkon ghadi trebah nharha men daba",
        "Ma3likch alfonon, hadi ghir wa7da w salina",
        "Dwa dialek kaytsenna f blassto b7al sahbtek l9dima",
        "Wa lfannana, lwa9t dial dwa ma kaytsennach l inspiration",
        "Kol nhar katakhdiha f wa9tha, jismek kaygoul lik merci azwina",
        "Yallah azwina, wa7da w rje3i l dakchi li katbghi",
        "Hana 3la li wa9fa m3a rasha, khudiha w kamli",
        "Sa7tek katstahl jouj d9aye9, w nti katstahli sa7a mzyana",
        "Guess who showed up for herself today .... nti, daba khudiha",
        "Dwa dialek ma ghadi ykhallikch, nti tani ma tkhallihch bo7do",
        "Ma kayn la stress la drama azwina, ghir dwa w lma w sourire",
        "Yallah lfannana, had lprise hiya note sgira f symphonie sa7tek",
        "Hana 3la chkon kat3ref belli lwa9t howa sirr",
        "Khudiha b7al l9ahwa dialek, b hdo2 w bla 3ajala",
        "Wa azwina, ghadda ghadi tchker rasek 3la had lwa7da",
        "Dwa dialek kaygoul lik: merci 7it ma nsitinich",
        "Guess who's close to being done for today .... ghir hadi azwina",
        "Yallah azwina, prise wa7da w nhar ykemmel 3la khir",
        "Hana 3la lfannana li ma katkhallish sa7etha f liste d attente",
        "Ma3likch alfonon, ana nfekrek w nti ghir diri l geste",
        "Kol prise cadeau sghir l rasek dial ghadda azwina",
        "Dwa dialek w nti team, w team dialna ma kaykhsserch",
        "Wa lwa9t, wa azwina, wa l7abba, w salina l7ikaya",
        "Yallah, khudiha w khalli nhar ydoz khfif 3lik",
        "Hana 3la chkon ghayakhd dwah w ykemmel b far7a",
        "Sa7a ma katjich b sedfa azwina, katji b had les gestes",
        "Guess who is the main character today .... khudi dwa dialek",
        "Bsa7a w lhna azwina, ylh khodi hada w kamli"
    ]
    static let countdownFemale: [String] = [
        "T7lila 9erbat azwina, w nti wajda b7al dima",
        "Hana 3la chkon ghadi ydoz t7lila w yrje3 b sourire",
        "Ma3likch alfonon, t7lila ghir étape w ghadi tdoz",
        "Guess who's counting down like a pro .... ba9i chwiya azwina",
        "T7lila ma katkhawwefch li dayra li 3liha, w nti dayra li 3lik",
        "Wa azwina, ghir chwiya dial dam w bzaf dial ra7a men be3d",
        "Hana 3la lfannana li kathtem b sa7etha bla drama",
        "Countdown kayn9es, w nti dima a9wa men lkhawf azwina",
        "Ma tfekrich bzaf, lyoum nhar 3adi w ana m3ak",
        "T7lila hiya tsawira sgira 3la sa7tek, machi imti7an azwina",
        "Guess who's almost there .... kamli hakda",
        "Yallah azwina, nhar b nhar w ghadi nwslo b hdo2",
        "Hana 3la chkon ghadi ythanna 3la rasso 9rib",
        "Sa7a hiya rras mal, w t7lila hiya l inventaire dialha azwina",
        "Ma3likch alfonon, ana nfekrek kol nhar w nti ghir sourire",
        "T7lila 9erbat walakin nti a9rab l ra7a azwina",
        "Wa lfannana, countdown ma kaytsennach, walakin nti wajda lih",
        "Kol nhar kaydoz b salam, w nhar t7lila ghadi ydoz tani b salam",
        "Hana 3la li kat3ref belli sa7etha aham",
        "Guess who is not scared of a little lab visit .... azwina",
        "Ghir wa9fa sgira f labo w rje3i l hayatak azwina",
        "T7lila machi 3adou, hiya sahbtek li katgoul lik l7a9i9a",
        "Yallah azwina, ba9i chwiya w tgouli salit w thannit",
        "Hana 3la chkon ghadi ykammel countdown b far7a",
        "Ma kayn la note la stress azwina, ghir jawab w ra7a",
        "Wa azwina, jismek ghadi ygoul lik merci 3la had l ihtimam",
        "Countdown sghir, w lhamas dialek kbir azwina",
        "Guess who's taking care of business .... t7lila 9erbat",
        "Ma3likch alfonon, nhar t7lila ghadi ydoz khfif 3lik",
        "Hana 3la lfannana li ma katkhallish lkhawf ykber",
        "T7lila ghir rendez-vous m3a sa7tek, w sa7tek katbghik azwina",
        "Yallah azwina, kol rappel ghir clin d oeil meni lik",
        "Ba9i ayam 9lal w twelli had l7ikaya ghir dikra azwina",
        "Wa azwina, nti 9adda w ana 3arefha men lwel",
        "Hana 3la chkon ghadi ydoz w yrje3 mertah",
        "Guess who's ready, steady, almost done .... azwina",
        "Ma tfekrich f nhar t7lila, 3ichi lyoum w khalli ghadda 3liya",
        "T7lila ghadi t3awnek tfahmi jismek, machi bach tkhawfek",
        "Yallah lfannana, countdown kayn9es w sourire kaytzad",
        "Hana 3la li wa9fa m3a sa7etha nhar b nhar",
        "Ghir dam sghir w jawab kbir, hadi hiya t7lila azwina",
        "Ma3likch alfonon, ana m3ak f countdown ligne b ligne",
        "Wa azwina, sa7tek katstahl had lwa9t sghir",
        "Guess who's going to be relieved very soon ....",
        "Bsa7a w lhna men daba azwina, t7lila ghadi tdoz b salam"
    ]
    static let praiseFemale: [String] = [
        "Hana 3la chkon khda dwah, bravo azwina",
        "Safii alfonon, prise tsajlat w nhar ykemmel",
        "Guess who did it again .... nti azwina, bravo",
        "Ma3likch, saliti w b sourire, hakda kaykounou lfannanat",
        "Bsa7a w lhna azwina, prise wslat l blastha",
        "Hana 3la li ma katnsach rasha",
        "Kol prise victoire sgira, w lyoum rba7ti azwina",
        "Wa lfannana, thabat howa sirr sa7a",
        "Merci 7it ma nsitich rasek lyoum azwina",
        "Prise tsajlat, w ana fakhora bik chwiya, ghir chwiya",
        "Yallah azwina, salina hadi, lba9i dial nhar dialek",
        "Bravo azwina, ghadda ghadi tchker rasek",
        "Geste sghir, far9 kbir, kamli hakda alfonon",
        "Hana 3la chkon dayra li 3liha w zayed",
        "Safii azwina, dwa khda blassto w nti khditi ra7tek",
        "Guess who's on a streak .... kamli azwina",
        "Mzyan bzaf, discipline b sourire hiya hadi azwina",
        "Prise confirmée, w sourire dialek howa l bonus",
        "Bravo azwina, la taakhir la nissyan lyoum",
        "Hana 3la lfannana li katjawb sa7etha b l ihtimam",
        "Hakda kaytsala wa9t dwa, b hdo2 w far7a azwina",
        "Nti 9adda w bentiha lyoum tani, bravo azwina",
        "Prise tsajlat f daftar sa7a, w daftar kaykber",
        "Bsa7tek azwina, daba kamli nhar w nti mertaha",
        "Guess who's the main character .... bravo alfonon"
    ]
    static let stockFemale: [String] = [
        "Guess who's close to finish her medicine .... matnsaych recharge azwina",
        "9arreb ytsala dwa azwina, wa9t recharge 9bel ma ykhlas",
        "Hana 3la chkon 9arreb ykammel dwah, zidi stock azwina",
        "Ma3likch alfonon, ghir matnsaych tjibi dwa jdid",
        "Stock kayn9es azwina, pharmacie kattsennak b sourire",
        "Guess who's almost out of medicine .... recharge time azwina",
        "Wa azwina, ba9i chwiya w ytsala, diri recharge daba",
        "Dwa dialek kaygoul lik: 9arrebt nsali, jib lia sahbi jdid",
        "Hana 3la lfannana li katfekker 9bel ma ykhlas stock",
        "Ma tkhallihch ytsala azwina, recharge w kamli b ra7a",
        "Stock sghir daba azwina, wa9t tzidi w tthannay",
        "Guess who needs a refill soon .... nti, w ana nfekrek"
    ]

    static func pool(_ category: DarijaCategory, female: Bool) -> [String] {
        switch (category, female) {
        case (.med, false): return medMale
        case (.med, true): return medFemale
        case (.countdown, false): return countdownMale
        case (.countdown, true): return countdownFemale
        case (.praise, false): return praiseMale
        case (.praise, true): return praiseFemale
        case (.stock, false): return stockMale
        case (.stock, true): return stockFemale
        }
    }

    static var totalPerGender: Int { medMale.count + countdownMale.count + praiseMale.count + stockMale.count }

    /// Next line from the shuffle bag, or nil when Darija lines are disabled.
    static func next(_ category: DarijaCategory, settings: AppSettings) -> String? {
        guard settings.darijaLines else { return nil }
        let female = settings.gender == .female
        let lines = pool(category, female: female)
        let suffix = female ? "_f" : "_m"
        let bagKey = "darija_bag10_\(category.rawValue)\(suffix)"
        let lastKey = "darija_last10_\(category.rawValue)\(suffix)"
        let defaults = UserDefaults.standard
        var bag = (defaults.array(forKey: bagKey) as? [Int] ?? []).filter { $0 >= 0 && $0 < lines.count }
        let last = defaults.object(forKey: lastKey) as? Int ?? -1
        if bag.isEmpty {
            bag = Array(lines.indices).shuffled()
            if bag.count > 1, bag.first == last { bag.swapAt(0, bag.count - 1) }
        }
        let index = bag.removeFirst()
        defaults.set(bag, forKey: bagKey)
        defaults.set(index, forKey: lastKey)
        return lines[index]
    }

    /// Stock-aware medication line: stock pool when close to finishing
    /// (stock <= alert threshold or <= ~3 days of supply), else normal pool.
    static func nextMedication(_ med: Medication, settings: AppSettings) -> String? {
        let perDay = med.perDay
        let days = perDay > 0 ? Double(med.stock) / perDay : 999
        if med.stock <= med.lowStock || days <= 3 {
            if let line = next(.stock, settings: settings) { return line }
        }
        return next(.med, settings: settings)
    }
}
