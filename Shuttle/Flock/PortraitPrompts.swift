import Foundation

struct PortraitPrompt: Identifiable {
    let id: Int
    private let defaultText: String

    var text: String {
        Bundle.main.localizedString(forKey: "portrait.\(id)", value: defaultText, table: "PortraitContent")
    }

    init(_ id: Int, _ text: String) {
        self.id = id
        self.defaultText = text
    }
}

enum PortraitPrompts {
    static let assignments: [PortraitPrompt] = [
        .init(1, "Make a side portrait at the bird’s eye level. Keep the whole body in the frame."),
        .init(2, "Return to the first spot and leave the same space above the head and below the toes."),
        .init(3, "Use soft morning light and keep the original background visible."),
        .init(4, "Make a front portrait with both feet visible."),
        .init(5, "Photograph the folded wing from the side without opening it."),
        .init(6, "Make a profile that shows the curve from the crown to the beak."),
        .init(7, "Leave enough room to show the whole tail, even if it is short."),
        .init(8, "Photograph the bird standing naturally on level ground."),
        .init(9, "Get down to ground level and include the legs in the frame."),
        .init(10, "Make a side portrait with a plain background so the feather edges stand out."),
        .init(11, "Make a close portrait of the face in shade."),
        .init(12, "Make a portrait as the bird turns toward your usual camera spot."),
        .init(13, "Finish the season with a full-body portrait from the original distance."),
        .init(14, "Begin a new season using the first portrait as your framing guide."),
        .init(15, "Capture the silhouette of the neck and back in soft daylight."),
        .init(16, "Frame the bird on the same patch of ground as last week."),
        .init(17, "Make a three-quarter portrait with one eye and the full tail visible."),
        .init(18, "Photograph the folded wings from behind while the bird stands still."),
        .init(19, "Make a side portrait that includes the ground line for scale."),
        .init(20, "Photograph the bird just after it pauses from foraging."),
        .init(21, "Frame the head and shoulders while keeping the eye in focus."),
        .init(22, "Make a portrait during the same hour of day as your first one."),
        .init(23, "Include the favorite resting spot in the background."),
        .init(24, "Photograph the bird from its other side and note what looks different."),
        .init(25, "Use the same distance as last week and leave the feet visible."),
        .init(26, "Revisit the opening pose and match the bird’s size in the frame."),
        .init(27, "Start the season with an eye-level portrait in even light."),
        .init(28, "Make a portrait that shows how high the tail is held."),
        .init(29, "Frame the bird beside a fixed feature of the coop to show its size."),
        .init(30, "Catch a quiet moment with the feathers lying flat."),
        .init(31, "Make a profile against a light background to show darker feathers."),
        .init(32, "Make a profile against a dark background to show pale feathers."),
        .init(33, "Photograph the bird taking a natural step from the side."),
        .init(34, "Frame the bird at the edge of its usual foraging area."),
        .init(35, "Use a wider shot to include the bird’s shadow and the whole body."),
        .init(36, "Make a head portrait while the bird looks toward a familiar sound."),
        .init(37, "Photograph the bird from behind and keep the tail centered."),
        .init(38, "Make a still portrait from the same ground marker as last week."),
        .init(39, "Close the season with the same side and crop as the opening frame."),
        .init(40, "Open the season with a full-body picture in the usual spot."),
        .init(41, "Frame the feet and the ends of the tail without zooming in."),
        .init(42, "Photograph the bird at the entrance to its shelter in indirect light."),
        .init(43, "Make a three-quarter portrait from the opposite side to week 17."),
        .init(44, "Catch a moment when the bird stretches its neck naturally."),
        .init(45, "Take a clear side portrait after the bird has settled from preening."),
        .init(46, "Frame the head and comb in soft side light."),
        .init(47, "Take a wider portrait as the bird crosses familiar ground."),
        .init(48, "Show the folded wing and tail together in the same frame."),
        .init(49, "Make a portrait in the same light as the start of this season."),
        .init(50, "Photograph the bird in its relaxed stance with the full outline visible."),
        .init(51, "Match the distance and camera height from last week."),
        .init(52, "Return to the first spot and repeat the opening portrait to close the year.")
    ]

    static let observations: [PortraitPrompt] = [
        .init(101, "Where does soft down still show between the feathers?"),
        .init(102, "Which part of the wing has the clearest feather edges?"),
        .init(103, "Does the neck have the same color as the back in shade?"),
        .init(104, "Describe the pattern across the breast in three words."),
        .init(105, "Which way do the tail feathers point when the bird is relaxed?"),
        .init(106, "Where do new feathers look shorter than the ones around them?"),
        .init(107, "How has the line from shoulder to tail changed?"),
        .init(108, "Are the feathers by the cheeks smooth, fluffy, or somewhere in between?"),
        .init(109, "How many distinct colors can you see in the folded wing?"),
        .init(110, "Is there a stripe that is easier to see than last week?"),
        .init(111, "Where are the ends of the feathers rounded or pointed?"),
        .init(112, "How does the feather color appear in sun compared with shade?"),
        .init(113, "Does the bird stand taller than it did in the first portrait?"),
        .init(114, "What does the bird do in the few seconds before a portrait?"),
        .init(115, "Which part of the yard does it explore first?"),
        .init(116, "How long does it pause after hearing a familiar sound?"),
        .init(117, "Does it scratch with one foot before pecking?"),
        .init(118, "What does a comfortable resting posture look like?"),
        .init(119, "Does it keep the tail still or move it while walking?"),
        .init(120, "Does it choose shade or sun when it takes a break?"),
        .init(121, "What does it look toward most often during the session?"),
        .init(122, "Does it walk the same path back to the coop this week?"),
        .init(123, "What changes in its pace when another bird approaches?"),
        .init(124, "What sound accompanies quiet foraging?"),
        .init(125, "Do the wing tips reach the same place on both sides?"),
        .init(126, "Is the feather pattern clearer on the left or right side?"),
        .init(127, "Which feathers settle last after a shake?"),
        .init(128, "What happens to the neck feathers as the bird turns?"),
        .init(129, "Does the tail outline look fuller than in the last picture?"),
        .init(130, "Are the edges of the breast feathers lighter than their centers?"),
        .init(131, "Where do the colors blend gradually into one another?"),
        .init(132, "Does the comb look different in this week’s light?"),
        .init(133, "What texture do the feathers on top of the head have?"),
        .init(134, "Which visible markings help you recognize this bird?"),
        .init(135, "Where is there a new patch of color compared with the first photo?"),
        .init(136, "How much of each leg is visible beneath the feathers?"),
        .init(137, "What does the bird do first after leaving its resting spot?"),
        .init(138, "Does it reach for food or watch before it moves closer?"),
        .init(139, "What movements make the feathers briefly fan out?"),
        .init(140, "Where does the bird go when the flock moves together?"),
        .init(141, "How does the bird hold its head before taking a step?"),
        .init(142, "Does it preen the same spot more than once today?"),
        .init(143, "Which spot does it choose for scratching or dust bathing?"),
        .init(144, "What changes as the yard becomes quieter?"),
        .init(145, "Does it stretch a wing or a leg when settling down?"),
        .init(146, "How does the bird respond when the usual photographer arrives?"),
        .init(147, "What familiar behavior did you notice in two different places?"),
        .init(148, "What change is easiest to see beside the first portrait?")
    ]
}
