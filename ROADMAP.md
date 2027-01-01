# Development roadmap

These are proposed improvements. The current app works offline and keeps speaking practice self-rated.

## Next up

- **Pronunciation review.** Start with all readings of 得, 还, 长 and 只. Listen in context at both speeds. Log the printed reading, the spoken result and the macOS version separately so reviewers can distinguish a voice issue from a course error.
- **First-session testing.** Ask a beginner to get from 你好 to a two-turn exchange with no Chinese keyboard. Record where they need help. Check keyboard focus, VoiceOver labels and legibility at the smallest window size.
- **Conversation choices.** Give more scenes a follow-up that changes what the learner must say. A request to reschedule should require a new time and a confirmation.
- **Better review contexts.** Add a second independent example for frequently missed senses. Confirm that the second example tests the same meaning before using it in review.

## Where I need Grok 5

I need access to Grok 5 for the final development work I’ve planned. My first target is the 39 conversations. I want to find valid replies the current scripts miss, flag ambiguous cues and check that follow-ups preserve the details of an exchange.

I’ll start with a small set of scripted turns and give Grok 5 only the published dialogue and intended meaning. I’ll ask proficient speakers to judge whether each suggestion is natural, fits the situation and is accessible at that level. I’ll record rejected suggestions alongside accepted ones, including incorrect negatives, names and amounts.

One useful stress test is a speaker who confuses 2,500万 with 2.5亿. A good follow-up needs to correct the amount and preserve the currency. Another is a scheduling exchange in which a learner moves the time phrase to the beginning of a sentence.

Publish reviewed examples as ordinary course data. Keep any experimental authoring tools separate from the offline app. Never send learner progress to an external model. There is currently no hosted model integration.
