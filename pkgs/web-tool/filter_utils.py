import re
from urllib.parse import urlsplit

_REMOVE_HOSTNAMES = [
    # Chinese content farms
    r"(.*\.)?csdn\.net$",
    r"(.*\.)?csdn\.com$",
    r"(.*\.)?php\.cn$",
    r"(.*\.)?runoob\.com$",
    r"(.*\.)?jiaocheng\.com$",
    r"(.*\.)?xuexila\.com$",
    r"(.*\.)?yisu\.com$",
    r"(.*\.)?yiibai\.com$",
    r"(.*\.)?biancheng\.net$",
    r"(.*\.)?jb51\.net$",
    r"(.*\.)?it1352\.com$",
    r"(.*\.)?codeleading\.com$",
    r"(.*\.)?kknews\.cc$",
    # Low-quality Chinese developer communities / cloud vendors
    r"(.*\.)?aliyun\.com$",
    r"(.*\.)?cloud\.tencent\.com$",
    r"(.*\.)?bbs\.huaweicloud\.com$",
    r"(.*\.)?segmentfault\.com$",
    r"(.*\.)?juejin\.cn$",
    r"(.*\.)?jianshu\.com$",
    # Chinese junk encyclopedias / Q&A
    r"(.*\.)?baike\.baidu\.com$",
    r"(.*\.)?zhidao\.baidu\.com$",
    r"(.*\.)?wenku\.baidu\.com$",
    r"(.*\.)?jingyan\.baidu\.com$",
    # English SEO farms / low-quality tutorial sites
    r"(.*\.)?w3schools\.com$",
    r"(.*\.)?tutorialspoint\.com$",
    r"(.*\.)?geeksforgeeks\.org$",
    r"(.*\.)?programiz\.com$",
    r"(.*\.)?javatpoint\.com$",
    r"(.*\.)?w3resource\.com$",
    r"(.*\.)?studytonight\.com$",
    r"(.*\.)?educba\.com$",
    r"(.*\.)?simplilearn\.com$",
    r"(.*\.)?edureka\.co$",
    # Visual/image clutter
    r"(.*\.)?pinterest\.com$",
    # Outdated or unhelpful official forums
    r"(.*\.)?answers\.microsoft\.com$",
    # Dictionary / reference sites
    r"(.*\.)?merriam-webster\.com$",
    r"(.*\.)?dictionary\.cambridge\.org$",
    r"(.*\.)?collinsdictionary\.com$",
    r"(.*\.)?oxfordlearnersdictionaries\.com$",
    r"(.*\.)?thefreedictionary\.com$",
    r"(.*\.)?dictionary\.com$",
    r"(.*\.)?thesaurus\.com$",
    r"(.*\.)?vocabulary\.com$",
    r"(.*\.)?etymonline\.com$",
    r"(.*\.)?en\.wiktionary\.org$",
    r"(.*\.)?wordreference\.com$",
    r"(.*\.)?macmillandictionary\.com$",
    r"(.*\.)?ldoceonline\.com$",
    r"(.*\.)?britannica\.com$",
    r"(.*\.)?yourdictionary\.com$",
    r"(.*\.)?lexico\.com$",
    r"(.*\.)?iciba\.com$",
    r"(.*\.)?dict\.cn$",
    r"(.*\.)?youdao\.com$",
    r"(.*\.)?fanyi\.baidu\.com$",
    r"(.*\.)?glosbe\.com$",
    r"(.*\.)?linguee\.com$",
    r"(.*\.)?deepl\.com$",
    r"(.*\.)?bab\.la$",
    r"(.*\.)?context\.reverso\.net$",
]

_LOW_PRIORITY_HOSTNAMES = [
    # Knowledge Q&A / blogs (occasionally useful but noisy)
    r"(.*\.)?zhihu\.com$",
    r"(.*\.)?quora\.com$",
    r"(.*\.)?medium\.com$",
    r"(.*\.)?dev\.to$",
    r"(.*\.)?hashnode\.com$",
    r"(.*\.)?dzone\.com$",
    r"(.*\.)?slant\.co$",
    # Tutorial sites still having some value (lowered to be observed)
    r"(.*\.)?baeldung\.com$",
]

_COMPILED_REMOVE = [re.compile(p, re.IGNORECASE) for p in _REMOVE_HOSTNAMES]
_COMPILED_LOW = [re.compile(p, re.IGNORECASE) for p in _LOW_PRIORITY_HOSTNAMES]


def _matches(hostname: str, patterns: list) -> bool:
    return any(p.search(hostname) for p in patterns)


def filter_and_rank(results: list[dict], max_results: int) -> list[dict]:
    """Remove unwanted hostnames, cap to max_results, then demote noisy domains."""
    # Slice before demoting so low-priority hits stay at the bottom of the top
    # max_results rather than getting evicted by over-fetched tail items.
    filtered = [
        r for r in results
        if not _matches(urlsplit(r["link"]).hostname or "", _COMPILED_REMOVE)
    ][:max_results]

    filtered.sort(
        key=lambda r: (
            _matches(urlsplit(r["link"]).hostname or "", _COMPILED_LOW),
            r["position"],
        )
    )

    for i, r in enumerate(filtered, start=1):
        r["position"] = i

    return filtered
