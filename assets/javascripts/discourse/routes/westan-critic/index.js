import DiscourseRoute from "discourse/routes/discourse";
import { ajax } from "discourse/lib/ajax";

function reviewedTimestamp(item) {
  const raw = item?.last_reviewed_at || item?.created_at || item?.release_date;
  const ms = raw ? Date.parse(raw) : 0;
  return Number.isFinite(ms) ? ms : 0;
}

export default class WestanCriticIndexRoute extends DiscourseRoute {
  async model() {
    const today = new Date();
    const weekStart = new Date(today);
    const day = weekStart.getDay();
    const daysSinceMonday = day === 0 ? 6 : day - 1;
    weekStart.setDate(weekStart.getDate() - daysSinceMonday);

    const weekEnd = new Date(weekStart);
    weekEnd.setDate(weekStart.getDate() + 6);

    const releasedSince = weekStart.toISOString().slice(0, 10);
    const releasedUntil = weekEnd.toISOString().slice(0, 10);

    const [thisWeek, recentAlbums, recentSingles, upcoming] = await Promise.all([
      ajax("/westan/critic/albums", {
        data: {
          released_since: releasedSince,
          released_until: releasedUntil,
          include_upcoming: "true",
          limit: 20,
        },
      }),
      ajax("/westan/critic/albums", {
        data: { type: "album", reviewed: "true", order: "reviewed", limit: 200 },
      }),
      ajax("/westan/critic/albums", {
        data: { type: "single", reviewed: "true", order: "reviewed", limit: 20 },
      }),
      ajax("/westan/critic/albums", {
        data: { upcoming: "true", include_upcoming: "true", limit: 1 },
      }),
    ]);

    const albumsList = recentAlbums.albums || [];
    const singlesList = recentSingles.albums || [];
    const byId = new Map();
    for (const item of [...albumsList, ...singlesList]) {
      if (item?.id && !byId.has(item.id)) {
        byId.set(item.id, item);
      }
    }
    const recentlyReviewed = [...byId.values()]
      .sort((a, b) => reviewedTimestamp(b) - reviewedTimestamp(a))
      .slice(0, 16);

    const topAlbums = albumsList
      .filter((a) => Number(a.avg_user_score || a.avg_critic_score || 0) > 0)
      .slice()
      .sort((a, b) => {
        const scoreDiff =
          Number(b.avg_user_score || b.avg_critic_score || 0) -
          Number(a.avg_user_score || a.avg_critic_score || 0);
        if (scoreDiff !== 0) {
          return scoreDiff;
        }
        const countDiff =
          Number(b.user_review_count || 0) - Number(a.user_review_count || 0);
        if (countDiff !== 0) {
          return countDiff;
        }
        return reviewedTimestamp(b) - reviewedTimestamp(a);
      })
      .slice(0, 10);

    return {
      thisWeek: thisWeek.albums || [],
      topAlbums,
      recentAlbums: albumsList.slice(0, 20),
      recentSingles: singlesList,
      recentlyReviewed,
      upcoming: (upcoming.albums || [])[0],
    };
  }
}
