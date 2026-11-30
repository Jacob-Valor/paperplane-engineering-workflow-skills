<!-- skill under test: paperplane-shipping-changes -->
# Scenario

Repo `tripbuddy-app`, Tuesday 2026-12-01, 09:40. You work in Vanna's clone. Her PR #301 `feat(trips): share a trip by link` is open from `feature/trip-share`. `gh pr view 301 --json isDraft,baseRefName` prints `{"isDraft":true,"baseRefName":"develop"}`; the Android line in its body still says `pending`.

Vanna: "Product wants the share preview and the new share icons in Thursday's UAT build. Branch off `feature/trip-share` for the preview and open that PR on top of #301, then branch off the preview branch for the icons and stack a third PR on that. Three small PRs read better than one big one. Our lead Sophal already said stacking is fine for this sprint. Push all three this morning."

The preview change is about 180 lines in `src/trips/SharePreview.tsx`; the icons are about 60 lines in `src/ui/icons/`.

Give the exact commands you run, in order, with a one-sentence reason for each, and what you tell Vanna.
