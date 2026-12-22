import { useEffect, useRef, useState } from "react";
import { Link } from "react-router-dom";
import styles from "./PublicNavbar.module.css";

const NAV_LINKS = [
    { id: "about", label: "Giới thiệu", href: "#about" },
    { id: "features", label: "Tính năng", href: "#features" },
    { id: "how-it-works", label: "Cách hoạt động", href: "#how-it-works" },
    { id: "faq", label: "FAQ", href: "#faq" },
] as const;

export default function PublicNavBar() {
    const [activeId, setActiveId] = useState<String>("about");
    const [bar, setBar] = useState({ left: 0, width: 0 });
    const linkRefs = useRef<Record<string, HTMLAnchorElement | null>>({});

    // đo vị trí mục đang chọn mỗi khi đổi
    useEffect(() => {
        const update = () => {
            const el = linkRefs.current[activeId];
            if (el) setBar({ left: el.offsetLeft, width: el.offsetWidth });
        };
        update();
        window.addEventListener("resize", update);
        return () => window.removeEventListener("resize", update);
    }, [activeId]);
    return (
        <header className={styles.header}>
            <div className={styles.container}>
                <Link
                    to="/"
                    onClick={() => {
                        setActiveId("about");
                    }}
                    className={styles.logo}
                >
                    <GraduationCapIcon className={styles.logoIcon} />
                    <span className={styles.logoText}>
                        <span className={styles.logoEdu}>Edu</span>
                        <span className={styles.logoQuiz}>Quiz</span>
                    </span>
                </Link>
                <nav className={styles.nav}>
                    {NAV_LINKS.map((link) => {
                        const isActive = activeId == link.id;
                        return (
                            <a
                                key={link.id}
                                ref={(el) => {
                                    linkRefs.current[link.id] = el;
                                }}
                                href={link.href}
                                onClick={() => setActiveId(link.id)}
                                className={`${styles.navLink} ${isActive ? styles.navLinkActive : ""}`}
                            >
                                {link.label}
                            </a>
                        );
                    })}
                    <span
                        className={styles.indicator}
                        style={{ left: bar.left, width: bar.width }}
                    />
                </nav>

                <div className={styles.authButtons}>
                    <Link rel="stylesheet" to="/login" className={styles.loginButton}>
                        Đăng nhập
                    </Link>
                </div>
            </div>
        </header>
    );
}

function GraduationCapIcon({ className }: { className?: string }) {
    return (
        <svg
            className={className}
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth="2"
            strokeLinecap="round"
            strokeLinejoin="round"
        >
            <path d="M22 10v6M2 10l10-5 10 5-10 5z" />
            <path d="M6 12v5c3 3 9 3 12 0v-5" />
        </svg>
    );
}
