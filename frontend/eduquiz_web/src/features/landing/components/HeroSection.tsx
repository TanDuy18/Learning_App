import {ArrowRightIcon, SparklesIcon} from "lucide-react";
import HomeIcon from "../../../assets/Home/HomeIcon.png";
import HomeNote from "../../../assets/Home/HomeNote.png";
import styles from "../../../features/landing/components/css/Hero.module.css";

export default function Hero() {
  return (
    <section className={styles.hero}>
      <div className={styles.container}>
        <div className={styles.content}>
          <span className={styles.badge}>
            <SparklesIcon size={16} />
            Học tập dễ dàng - Hiệu quả hơn
          </span>

          <h1 className={styles.title}>
            Luyện đề trắc nghiệm
            <span className={styles.highlight}>Đúng hướng - Vững tương lai</span>
          </h1>

          <p className={styles.description}>
            EduQuiz là nền tảng hỗ trợ học tập và luyện thi trắc nghiệm, giúp bạn
            ôn tập kiến thức, rèn luyện kỹ năng làm bài và theo dõi kết quả học
            tập.
          </p>

          <div className={styles.actions}>
            <a href="/register" className={`${styles.btn} ${styles.btnPrimary}`}>
              Đăng ký miễn phí
              <ArrowRightIcon size={16} />
            </a>
            <a href="#explore" className={`${styles.btn} ${styles.btnOutline}`}>
              Khám phá EduQuiz
            </a>
          </div>
        </div>

        <div className={styles.card}>
          <img src={HomeIcon} alt="Học tập cùng EduQuiz" />
        </div>
      </div>
    </section>
  );
}
