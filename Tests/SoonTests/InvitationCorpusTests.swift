import Foundation
import Testing
@testable import Soon

// Corpus d'invitations réelles par leur forme, fictives par leur contenu (noms, domaines
// example.*, identifiants et codes inventés). Un fichier par corps d'invitation dans
// Fixtures/Invitations ; le résultat attendu de MeetingLinkDetector est décrit ici.
//
// Convention de `link` : l'URL désenveloppée (Safe Links, urldefense, google.com/url)
// telle qu'écrite dans le texte, entités HTML décodées, ponctuation finale retirée.
// Une URL coupée sur deux lignes entre chevrons (Outlook, texte brut) est recollée.

/// Un cas du corpus : le corps d'invitation (fichier), le lieu et l'URL de l'évènement
/// facultatifs, puis le lien attendu (`nil` partout si aucun lien ne doit être trouvé).
struct InvitationCase: Sendable, CustomTestStringConvertible {
    let file: String
    var location: String? = nil
    var url: String? = nil
    let provider: MeetingProvider?
    let link: String?
    let source: LinkSource?

    var testDescription: String {
        var text = file
        if location != nil { text += " + lieu" }
        if url != nil { text += " + URL" }
        return text
    }
}

@Suite("Corpus d'invitations")
struct InvitationCorpusTests {
    static let cases: [InvitationCase] = [
        InvitationCase(file: "teams-safelinks-plain.txt",
                       provider: .teams,
                       link: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_NzQ5ZjFhYjItMGE3Ny00ZmJmLWE2ZDEtZmFrZTAwMDAwMDAx%40thread.v2/0?context=%7b%22Tid%22%3a%2200000000-1111-2222-3333-444444444444%22%2c%22Oid%22%3a%2255555555-6666-7777-8888-999999999999%22%7d",
                       source: .notes),
        InvitationCase(file: "teams-safelinks-html.html",
                       provider: .teams,
                       link: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_YmFkY2FmZTAtMTIzNC00NTY3LTg5YWItZmFrZTAwMDAwMDAy%40thread.v2/0?context=%7b%22Tid%22%3a%22aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee%22%2c%22Oid%22%3a%2211111111-2222-3333-4444-555555555555%22%7d",
                       source: .notes),
        InvitationCase(file: "teams-safelinks-html-fr.html",
                       provider: .teams,
                       link: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_ZnItaHRtbC1mYWtlLTAwMDAtMDAwMC1mYWtlMDAwMDA3%40thread.v2/0?context=%7b%22Tid%22%3a%2277777777-1111-2222-3333-888888888888%22%2c%22Oid%22%3a%22abcdefab-cdef-abcd-efab-cdefabcdefab%22%7d",
                       source: .notes),
        InvitationCase(file: "teams-several-links.txt",
                       provider: .teams,
                       link: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_ZmFrZWZha2UtYWJjZC00ZWZnLWhpamstZmFrZTAwMDAwMDAz%40thread.v2/0?context=%7b%22Tid%22%3a%2212345678-90ab-cdef-1234-567890abcdef%22%2c%22Oid%22%3a%22fedcba98-7654-3210-fedc-ba9876543210%22%7d",
                       source: .notes),
        InvitationCase(file: "teams-dialin-first-fr.txt",
                       provider: .teams,
                       link: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_Y29taXRlLXNlY3UtZmFrZS0wMDAwLWZha2UwMDAwMDAwNA%40thread.v2/0?context=%7b%22Tid%22%3a%2299999999-8888-7777-6666-555555555555%22%2c%22Oid%22%3a%2244444444-3333-2222-1111-000000000000%22%7d",
                       source: .notes),
        InvitationCase(file: "teams-new-meet-format.txt",
                       provider: .teams,
                       link: "https://teams.microsoft.com/meet/34567890123456?p=AbCdEfGhIjKlMnOp",
                       source: .notes),
        InvitationCase(file: "teams-live-consumer.txt",
                       provider: .teams,
                       link: "https://teams.live.com/meet/9876543210987?p=ZyXwVuTsRqPoNm",
                       source: .notes),
        InvitationCase(file: "teams-angle-brackets-wrapped.txt",
                       provider: .teams,
                       link: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_d3JhcHBlZC1saW5lLWZha2UtMDAwMC1mYWtlMDAwMDAwMDU%40thread.v2/0?context=%7b%22Tid%22%3a%2213572468-1357-2468-1357-246813572468%22%2c%22Oid%22%3a%2286427531-8642-7531-8642-753186427531%22%7d",
                       source: .notes),
        InvitationCase(file: "teams-forwarded-twice.txt",
                       provider: .teams,
                       link: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_Zm9yd2FyZGVkLXR3aWNlLWZha2UtMDAwMC0wMDAwMDAwNg%40thread.v2/0?context=%7b%22Tid%22%3a%2210101010-2020-3030-4040-505050505050%22%2c%22Oid%22%3a%2260606060-7070-8080-9090-a0a0a0a0a0a0%22%7d",
                       source: .notes),
        InvitationCase(file: "teams-cloud-microsoft.txt",
                       provider: .teams,
                       link: "https://teams.cloud.microsoft/meet/45678901234567?p=QrStUvWxYzAbCd",
                       source: .notes),
        InvitationCase(file: "teams-only-meeting-options.txt",
                       provider: nil,
                       link: nil,
                       source: nil),
        InvitationCase(file: "zoom-password.txt",
                       provider: .zoom,
                       link: "https://us02web.zoom.us/j/81234567890?pwd=bXlGYWtlUGFzc3dvcmRGb3JUZXN0cw.1",
                       source: .notes),
        InvitationCase(file: "zoom-vanity.txt",
                       provider: .zoom,
                       link: "https://example.zoom.us/my/marie.dupont",
                       source: .notes),
        InvitationCase(file: "zoom-download-first.txt",
                       provider: .zoom,
                       link: "https://example.zoom.us/j/93456789012?pwd=QmFkUGFzc3dvcmRGb3JEb3dubG9hZA",
                       source: .notes),
        InvitationCase(file: "zoom-gov.txt",
                       provider: .zoom,
                       link: "https://example.zoomgov.com/j/1612345678?pwd=R292UGFzc3dvcmRGYWtl",
                       source: .notes),
        InvitationCase(file: "zoom-forwarded-fr.txt",
                       provider: .zoom,
                       link: "https://example.zoom.us/j/85678901234?pwd=RnJlbmNoUGFzc3dvcmRGYWtl",
                       source: .notes),
        InvitationCase(file: "meet-google-calendar.txt",
                       provider: .meet,
                       link: "https://meet.google.com/xyz-abcd-efg",
                       source: .notes),
        InvitationCase(file: "meet-google-redirect.html",
                       provider: .meet,
                       link: "https://meet.google.com/kjh-gfdp-mnb",
                       source: .notes),
        InvitationCase(file: "meet-fr.txt",
                       provider: .meet,
                       link: "https://meet.google.com/qrs-tuvw-xyz",
                       source: .notes),
        InvitationCase(file: "webex-personal-room.txt",
                       provider: .webex,
                       link: "https://example.webex.com/meet/jdupont",
                       source: .notes),
        InvitationCase(file: "webex-jphp.txt",
                       provider: .webex,
                       link: "https://example.webex.com/example/j.php?MTID=m0123456789abcdef0123456789abcdef",
                       source: .notes),
        InvitationCase(file: "webex-help-first.txt",
                       provider: .webex,
                       link: "https://example.webex.com/wbxmjs/joinservice/sites/example/meeting/download/abcdef0123456789abcdef0123456789?siteurl=example&MTID=mabcdef0123456789abcdef0123456789",
                       source: .notes),
        InvitationCase(file: "slack-huddle.txt",
                       provider: .slack,
                       link: "https://app.slack.com/huddle/T01ABCDEF/C02GHIJKL",
                       source: .notes),
        InvitationCase(file: "facetime.txt",
                       provider: .facetime,
                       link: "https://facetime.apple.com/join#v=1&p=AbCdEfGh123&k=XyZ987WvU",
                       source: .notes),
        InvitationCase(file: "goto-meet.txt",
                       provider: .gotomeeting,
                       link: "https://meet.goto.com/123456789",
                       source: .notes),
        InvitationCase(file: "goto-global.txt",
                       provider: .gotomeeting,
                       link: "https://global.gotomeeting.com/join/987654321",
                       source: .notes),
        InvitationCase(file: "whereby.txt",
                       provider: .whereby,
                       link: "https://whereby.com/example-standup",
                       source: .notes),
        InvitationCase(file: "jitsi.txt",
                       provider: .jitsi,
                       link: "https://meet.jit.si/ExampleTeamRetro",
                       source: .notes),
        InvitationCase(file: "chime.txt",
                       provider: .chime,
                       link: "https://chime.aws/1234567890",
                       source: .notes),
        InvitationCase(file: "proofpoint-v3-zoom.txt",
                       provider: .zoom,
                       link: "https://example.zoom.us/j/91234567890?pwd=ZmFrZVB3ZDEyMw",
                       source: .notes),
        InvitationCase(file: "proofpoint-v2-meet.txt",
                       provider: .meet,
                       link: "https://meet.google.com/abc-defg-hij",
                       source: .notes),
        InvitationCase(file: "in-person-room-fr.txt",
                       provider: nil,
                       link: nil,
                       source: nil),
        InvitationCase(file: "phone-only.txt",
                       provider: nil,
                       link: nil,
                       source: nil),
        InvitationCase(file: "empty.txt",
                       provider: nil,
                       link: nil,
                       source: nil),
        InvitationCase(file: "teams-safelinks-plain.txt",
                       location: "https://example.zoom.us/j/97531086420?pwd=TG9jYXRpb25XaW5z",
                       provider: .zoom,
                       link: "https://example.zoom.us/j/97531086420?pwd=TG9jYXRpb25XaW5z",
                       source: .location),
        InvitationCase(file: "zoom-password.txt",
                       location: "https://example.zoom.us/j/97531086420",
                       url: "https://meet.google.com/url-wins-now",
                       provider: .meet,
                       link: "https://meet.google.com/url-wins-now",
                       source: .eventURL),
        InvitationCase(file: "teams-new-meet-format.txt",
                       location: "Salle Everest, 3e étage",
                       provider: .teams,
                       link: "https://teams.microsoft.com/meet/34567890123456?p=AbCdEfGhIjKlMnOp",
                       source: .notes),
        InvitationCase(file: "teams-dialin-first-fr.txt",
                       location: "Réunion Microsoft Teams",
                       provider: .teams,
                       link: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_Y29taXRlLXNlY3UtZmFrZS0wMDAwLWZha2UwMDAwMDAwNA%40thread.v2/0?context=%7b%22Tid%22%3a%2299999999-8888-7777-6666-555555555555%22%2c%22Oid%22%3a%2244444444-3333-2222-1111-000000000000%22%7d",
                       source: .notes),
        InvitationCase(file: "webex-jphp.txt",
                       url: "https://calendar.example.com/events/42",
                       provider: .webex,
                       link: "https://example.webex.com/example/j.php?MTID=m0123456789abcdef0123456789abcdef",
                       source: .notes)
    ]

    @Test("Lien trouvé dans chaque invitation", arguments: cases)
    func detectsLink(_ invitation: InvitationCase) throws {
        let notes = try Self.load(invitation.file)
        let result = MeetingLinkDetector.detect(
            url: invitation.url.flatMap { URL(string: $0) },
            location: invitation.location,
            notes: notes
        )
        #expect(result?.provider == invitation.provider)
        #expect(result?.webURL.absoluteString == invitation.link)
        #expect(result?.source == invitation.source)
    }

    /// Chaque fichier du dossier a son attendu : un fichier ajouté sans attendu ne passe pas inaperçu.
    @Test("Chaque fichier du corpus est décrit")
    func everyFixtureIsListed() throws {
        let folder = try #require(Bundle.module.url(forResource: "Invitations", withExtension: nil, subdirectory: "Fixtures"))
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { !$0.hasPrefix(".") }
        let listed = Set(Self.cases.map(\.file))
        for name in names {
            #expect(listed.contains(name), "Fixtures/Invitations/\(name) n'a pas d'attendu dans InvitationCorpusTests.cases")
        }
        for name in listed {
            #expect(names.contains(name), "\(name) est décrit mais absent de Fixtures/Invitations")
        }
    }

    /// Contenu d'un fichier du corpus (UTF-8).
    static func load(_ file: String) throws -> String {
        let name = (file as NSString).deletingPathExtension
        let ext = (file as NSString).pathExtension
        let url = try #require(Bundle.module.url(forResource: name, withExtension: ext, subdirectory: "Fixtures/Invitations"))
        return try String(contentsOf: url, encoding: .utf8)
    }
}
