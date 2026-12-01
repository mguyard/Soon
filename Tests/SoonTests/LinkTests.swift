import Foundation
import Testing
@testable import Soon

@Suite("Enveloppes de sécurité")
struct LinkUnwrapperTests {
    @Test("Safe Links : paramètre « url » décodé une fois")
    func safeLinks() {
        let wrapped = "https://eur02.safelinks.protection.outlook.com/?url=https%3A%2F%2Fexample.zoom.us%2Fj%2F123456789%3Fpwd%3Dabc&data=05%7C01&reserved=0"
        #expect(LinkUnwrapper.unwrap(wrapped) == "https://example.zoom.us/j/123456789?pwd=abc")
    }

    @Test("Safe Links imbriqués (invitation transférée deux fois)")
    func nested() {
        let inner = "https://nam12.safelinks.protection.outlook.com/?url=https%3A%2F%2Fmeet.google.com%2Fabc-defg-hij&reserved=0"
        let outer = "https://eur03.safelinks.protection.outlook.com/?url=" + inner.addingPercentEncoding(withAllowedCharacters: .alphanumerics)! + "&reserved=0"
        #expect(LinkUnwrapper.unwrap(outer) == "https://meet.google.com/abc-defg-hij")
    }

    @Test("Proofpoint v2 et v3, redirection Google")
    func otherWrappers() {
        #expect(LinkUnwrapper.unwrap("https://urldefense.proofpoint.com/v2/url?u=https-3A__meet.google.com_abc-2Ddefg-2Dhij&d=DwMF&c=x")
                == "https://meet.google.com/abc-defg-hij")
        #expect(LinkUnwrapper.unwrap("https://urldefense.com/v3/__https://example.zoom.us/j/123456789__;!!AbC!xyz$")
                == "https://example.zoom.us/j/123456789")
        #expect(LinkUnwrapper.unwrap("https://www.google.com/url?q=https://meet.google.com/abc-defg-hij&sa=D&source=calendar")
                == "https://meet.google.com/abc-defg-hij")
    }

    @Test("Ponctuation finale retirée, parenthèses équilibrées gardées")
    func punctuation() {
        #expect(LinkUnwrapper.trimTrailingPunctuation("https://zoom.us/j/1).") == "https://zoom.us/j/1")
        #expect(LinkUnwrapper.trimTrailingPunctuation("https://example.com/a_(b)") == "https://example.com/a_(b)")
    }
}

@Suite("Texte des invitations")
struct InvitationTextTests {
    @Test("HTML : adresse des liens gardée, entités décodées")
    func html() {
        let body = #"<html><body><p>Bonjour,</p><a href="https://example.zoom.us/j/1?pwd=a&amp;b=c">Rejoindre</a></body></html>"#
        let text = InvitationText.normalized(body)
        #expect(text.contains("https://example.zoom.us/j/1?pwd=a&b=c"))
        #expect(text.contains("Rejoindre"))
        #expect(!text.contains("<p>"))
    }

    @Test("Texte brut avec une adresse e-mail entre chevrons : pas pris pour du HTML, lien gardé")
    func notHTML() {
        let body = "De : Paul Dupont <p.dupont@example.com>\nRejoindre : <https://teams.microsoft.com/l/meetup-join/19%3ameeting_x%40thread.v2/0>"
        #expect(!InvitationText.looksLikeHTML(body))
        #expect(MeetingLinkDetector.detect(url: nil, location: nil, notes: body)?.provider == .teams)
        #expect(InvitationText.looksLikeHTML("<p>Bonjour</p>"))
        #expect(InvitationText.looksLikeHTML("<br/>"))
    }

    @Test("Adresse coupée entre chevrons recollée")
    func brackets() {
        let text = InvitationText.normalized("Join: <https://teams.microsoft.com/l/meetup-join/19%3a\nmeeting_abc%40thread.v2/0>")
        #expect(text.contains("<https://teams.microsoft.com/l/meetup-join/19%3ameeting_abc%40thread.v2/0>"))
    }
}

@Suite("Services reconnus")
struct ProviderTests {
    @Test("Liens à ignorer", arguments: [
        "https://teams.microsoft.com/meetingOptions/?organizerId=1",
        "https://aka.ms/JoinTeamsMeeting",
        "https://go.microsoft.com/fwlink/?linkid=2147",
        "https://zoom.us/download",
        "https://support.zoom.us/hc",
        "https://help.webex.com/fr-fr",
        "https://support.google.com/a/users/answer/9282720",
        "https://example.com/j/123"
    ])
    func ignored(link: String) {
        #expect(MeetingLinkDetector.provider(for: URL(string: link)!) == nil)
    }

    @Test("Services", arguments: [
        ("https://teams.microsoft.com/l/meetup-join/19%3ameeting_x%40thread.v2/0", MeetingProvider.teams),
        ("https://example.zoom.us/my/marie.dupont", .zoom),
        ("zoommtg://zoom.us/join?confno=123", .zoom),
        ("https://meet.google.com/abc-defg-hij", .meet),
        ("https://example.webex.com/meet/marie.dupont", .webex),
        ("https://example.webex.com/example/j.php?MTID=m1234", .webex),
        ("https://app.slack.com/huddle/T0000/C0000", .slack),
        ("https://facetime.apple.com/join#v=1&p=abc", .facetime),
        ("https://meet.goto.com/123456789", .gotomeeting),
        ("https://whereby.com/equipe-produit", .whereby),
        ("https://meet.jit.si/EquipeProduit", .jitsi),
        ("https://chime.aws/1234567890", .chime)
    ])
    func providers(link: String, provider: MeetingProvider) {
        #expect(MeetingLinkDetector.provider(for: URL(string: link)!) == provider)
    }

    @Test("Lien sans « https:// » trouvé même après une autre adresse")
    func bareLinkAfterOther() {
        let link = MeetingLinkDetector.detect(url: nil, location: "https://maps.example.com/salle-3 ou zoom.us/j/81234567890", notes: nil)
        #expect(link?.webURL.absoluteString == "https://zoom.us/j/81234567890")
    }

    @Test("Lien sans « https:// » dans le lieu")
    func bareLink() {
        let link = MeetingLinkDetector.detect(url: nil, location: "zoom.us/j/81234567890", notes: nil)
        #expect(link?.webURL.absoluteString == "https://zoom.us/j/81234567890")
        #expect(link?.source == .location)
    }
}

@Suite("Ouverture dans l'app native")
struct NativeLinkRewriterTests {
    func native(_ link: String, _ provider: MeetingProvider) -> String? {
        NativeLinkRewriter.nativeURL(for: MeetingLink(provider: provider, webURL: URL(string: link)!, source: .notes))?.absoluteString
    }

    @Test("Zoom avec mot de passe")
    func zoom() {
        #expect(native("https://example.zoom.us/j/81234567890?pwd=AbC123", .zoom)
                == "zoommtg://example.zoom.us/join?action=join&confno=81234567890&pwd=AbC123")
        #expect(native("https://zoom.us/j/81234567890", .zoom) == "zoommtg://zoom.us/join?action=join&confno=81234567890")
        #expect(native("https://example.zoom.us/my/marie", .zoom) == nil)
    }

    @Test("Teams : msteams:// avec le même domaine, le même chemin et la même requête")
    func teams() {
        #expect(native("https://teams.microsoft.com/l/meetup-join/19%3ameeting_x%40thread.v2/0?context=%7b%22Tid%22%7d", .teams)
                == "msteams://teams.microsoft.com/l/meetup-join/19%3ameeting_x%40thread.v2/0?context=%7b%22Tid%22%7d")
        #expect(native("https://teams.microsoft.com/meet/12345678901234?p=AbCdEf", .teams)
                == "msteams://teams.microsoft.com/meet/12345678901234?p=AbCdEf")
        #expect(native("https://teams.cloud.microsoft/meet/12345678901234?p=AbCdEf", .teams)
                == "msteams://teams.cloud.microsoft/meet/12345678901234?p=AbCdEf")
        #expect(native("https://teams.live.com/meet/9876543210987?p=ZyXwVu", .teams)
                == "msteams://teams.live.com/meet/9876543210987?p=ZyXwVu")
        #expect(native("https://gov.teams.microsoft.us/l/meetup-join/19%3ameeting_x%40thread.v2/0", .teams)
                == "msteams://gov.teams.microsoft.us/l/meetup-join/19%3ameeting_x%40thread.v2/0")
        #expect(native("msteams:/l/meetup-join/19%3ameeting_x%40thread.v2/0", .teams)
                == "msteams:/l/meetup-join/19%3ameeting_x%40thread.v2/0")
    }

    @Test("Teams : rien hors d'un lien de réunion Teams (lien proposé par l'IA, options de réunion)")
    func teamsOtherHosts() {
        #expect(native("https://video.example.org/salle/4821", .teams) == nil)
        #expect(native("https://teams.microsoft.com/meetingOptions/?organizerId=x", .teams) == nil)
    }

    @Test("App dans la Corbeille : ignorée")
    func trashedApp() {
        #expect(NativeLinkRewriter.isInTrash(URL(fileURLWithPath: "/Users/marie/.Trash/Microsoft Teams.app")))
        #expect(NativeLinkRewriter.isInTrash(URL(fileURLWithPath: "/Volumes/Data/.Trashes/501/Microsoft Teams.app")))
        #expect(!NativeLinkRewriter.isInTrash(URL(fileURLWithPath: "/Applications/Microsoft Teams.app")))
        #expect(!NativeLinkRewriter.isInTrash(URL(fileURLWithPath: "/Users/marie/Applications/zoom.us.app")))
    }

    @Test("Webex, et rien pour les autres services")
    func others() {
        #expect(native("https://example.webex.com/meet/marie", .webex) == "webex://example.webex.com/meet/marie")
        #expect(native("https://meet.google.com/abc-defg-hij", .meet) == nil)
    }
}

@Suite("Garde-fou d'Apple Intelligence")
struct LinkGroundingTests {
    let body = "Rejoindre depuis votre navigateur : https://video.example.org/salle/4821 (code 1234)"

    @Test("Lien présent tel quel : retenu, marqué IA")
    func accepted() {
        let link = LinkGrounding.accept(proposedURL: "https://video.example.org/salle/4821", providerName: "BlueJeans", sourceText: body)
        #expect(link?.webURL.absoluteString == "https://video.example.org/salle/4821")
        #expect(link?.source == .ai)
        #expect(link?.provider == .other)
    }

    @Test("Lien inventé, modifié ou non web : refusé", arguments: [
        "https://video.example.org/salle/4822",
        "https://video.example.org/salle",
        "video.example.org/salle/4821",
        "ftp://video.example.org/salle/4821",
        "http://video.example.org/salle/4821",
        "",
        "null"
    ])
    func rejected(proposed: String) {
        #expect(LinkGrounding.accept(proposedURL: proposed, providerName: nil, sourceText: body) == nil)
    }

    @Test("Service inconnu : le nom du site est affiché")
    func displayName() {
        let link = LinkGrounding.accept(proposedURL: "https://video.example.org/salle/4821", providerName: nil, sourceText: body)
        #expect(link?.displayName == "video.example.org")
    }

    @Test("Adresse collée à la fin d'une autre : refusée")
    func embedded() {
        let text = "Voir https://tracker.example.com/r?u=https://video.example.org/salle/4821 pour rejoindre"
        #expect(LinkGrounding.accept(proposedURL: "https://video.example.org/salle/4821", providerName: nil, sourceText: text) == nil)
    }

    @Test("Lien caché derrière Safe Links : retenu après désenveloppement")
    func safeLinks() {
        let wrapped = "Lien : https://eur02.safelinks.protection.outlook.com/?url=https%3A%2F%2Fvideo.example.org%2Fsalle%2F4821&reserved=0"
        #expect(LinkGrounding.accept(proposedURL: "https://video.example.org/salle/4821", providerName: nil, sourceText: wrapped) != nil)
    }

    @Test("Texte trop long : début et fin gardés")
    func trimming() {
        let long = String(repeating: "a", count: 5000) + "MILIEU" + String(repeating: "b", count: 5000)
        let trimmed = LinkGrounding.trimmedForModel(long, limit: 3000)
        #expect(trimmed.count < 3100)
        #expect(trimmed.hasPrefix("aaa"))
        #expect(trimmed.hasSuffix("bbb"))
    }
}
