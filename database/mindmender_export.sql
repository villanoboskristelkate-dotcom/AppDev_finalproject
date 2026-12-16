-- MariaDB dump 10.19  Distrib 10.4.32-MariaDB, for Win64 (AMD64)
--
-- Host: localhost    Database: mindmender
-- ------------------------------------------------------
-- Server version	10.4.32-MariaDB

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `mindmender`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `mindmender` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */;

USE `mindmender`;

--
-- Table structure for table `affirmations`
--

DROP TABLE IF EXISTS `affirmations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `affirmations` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `category_id` bigint(20) unsigned DEFAULT NULL,
  `text` varchar(500) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_affirmations_category` (`category_id`),
  CONSTRAINT `fk_affirmations_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=29 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `affirmations`
--

LOCK TABLES `affirmations` WRITE;
/*!40000 ALTER TABLE `affirmations` DISABLE KEYS */;
INSERT INTO `affirmations` VALUES (1,2,'I can take this one moment at a time.',1,'2026-12-16 14:58:48'),(2,2,'Rest is a valid part of making progress.',1,'2026-12-16 14:58:48'),(3,2,'I am allowed to begin again, gently.',1,'2026-12-16 14:58:48'),(4,2,'I can give myself permission to pause.',1,'2026-12-17 00:00:00'),(5,2,'My worth is not measured by my productivity.',1,'2026-12-17 00:00:00'),(6,2,'Small steps are meaningful steps.',1,'2026-12-17 00:00:00'),(7,2,'I deserve patience, including from myself.',1,'2026-12-17 00:00:00'),(8,2,'I can ask for help when I need it.',1,'2026-12-17 00:00:00'),(9,2,'I am learning, even when progress feels slow.',1,'2026-12-17 00:00:00'),(10,2,'I can focus on what is within my control.',1,'2026-12-17 00:00:00'),(11,2,'I do not have to solve everything today.',1,'2026-12-17 00:00:00'),(12,2,'My feelings are valid, and they will change.',1,'2026-12-17 00:00:00'),(13,2,'I can begin again without judging yesterday.',1,'2026-12-17 00:00:00'),(14,2,'I am allowed to set boundaries that protect my energy.',1,'2026-12-17 00:00:00'),(15,2,'Taking a break can help me return with care.',1,'2026-12-17 00:00:00'),(16,2,'I bring strengths that are uniquely mine.',1,'2026-12-17 00:00:00'),(17,2,'I can meet uncertainty one step at a time.',1,'2026-12-17 00:00:00'),(18,2,'I am more than one difficult moment.',1,'2026-12-17 00:00:00'),(19,2,'I can notice what is going well, however small.',1,'2026-12-17 00:00:00'),(20,2,'I deserve kindness on ordinary days too.',1,'2026-12-17 00:00:00'),(21,2,'I can choose a pace that supports my wellbeing.',1,'2026-12-17 00:00:00'),(22,2,'Asking questions is part of learning.',1,'2026-12-17 00:00:00'),(23,2,'I can celebrate effort, not only outcomes.',1,'2026-12-17 00:00:00'),(24,2,'I am allowed to make room for joy.',1,'2026-12-17 00:00:00'),(25,2,'I can learn from a challenge without defining myself by it.',1,'2026-12-17 00:00:00'),(26,2,'I can take up space and share my perspective.',1,'2026-12-17 00:00:00'),(27,2,'I do not need to be perfect to be proud of myself.',1,'2026-12-17 00:00:00'),(28,2,'I can offer myself the same understanding I give a friend.',1,'2026-12-17 00:00:00');
/*!40000 ALTER TABLE `affirmations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `api_tokens`
--

DROP TABLE IF EXISTS `api_tokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `api_tokens` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `token_hash` char(64) NOT NULL,
  `expires_at` datetime NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_api_tokens_hash` (`token_hash`),
  KEY `idx_api_tokens_user` (`user_id`),
  KEY `idx_api_tokens_expiry` (`expires_at`),
  CONSTRAINT `fk_api_tokens_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `api_tokens`
--

LOCK TABLES `api_tokens` WRITE;
/*!40000 ALTER TABLE `api_tokens` DISABLE KEYS */;
/*!40000 ALTER TABLE `api_tokens` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `breathing_exercises`
--

DROP TABLE IF EXISTS `breathing_exercises`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `breathing_exercises` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `category_id` bigint(20) unsigned DEFAULT NULL,
  `title` varchar(140) NOT NULL,
  `description` text DEFAULT NULL,
  `inhale_seconds` tinyint(3) unsigned NOT NULL DEFAULT 4,
  `hold_seconds` tinyint(3) unsigned NOT NULL DEFAULT 4,
  `exhale_seconds` tinyint(3) unsigned NOT NULL DEFAULT 4,
  `rounds` tinyint(3) unsigned NOT NULL DEFAULT 4,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_breathing_category` (`category_id`),
  CONSTRAINT `fk_breathing_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `breathing_exercises`
--

LOCK TABLES `breathing_exercises` WRITE;
/*!40000 ALTER TABLE `breathing_exercises` DISABLE KEYS */;
INSERT INTO `breathing_exercises` VALUES (1,1,'Box breathing','A simple, steady breathing pattern. Stop if you feel uncomfortable.',4,4,4,4,1,'2026-12-16 14:58:48'),(2,1,'Easy longer exhale','Breathe in gently, then let your exhale last a little longer. Return to normal breathing if uncomfortable.',4,0,6,5,1,'2026-12-16 14:58:48'),(3,1,'Steady breathing','A gentle, even rhythm. Adjust the pace or stop whenever you need.',4,0,4,6,1,'2026-12-16 14:58:48');
/*!40000 ALTER TABLE `breathing_exercises` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `categories`
--

DROP TABLE IF EXISTS `categories`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `categories` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(80) NOT NULL,
  `slug` varchar(90) NOT NULL,
  `kind` enum('breathing','affirmation','sound') NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_categories_slug` (`slug`),
  KEY `idx_categories_kind` (`kind`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `categories`
--

LOCK TABLES `categories` WRITE;
/*!40000 ALTER TABLE `categories` DISABLE KEYS */;
INSERT INTO `categories` VALUES (1,'Calming breath','calming-breath','breathing','Short guided breathing practices','2026-12-16 14:58:48'),(2,'Self compassion','self-compassion','affirmation','Gentle reminders for difficult days','2026-12-16 14:58:48'),(3,'Nature sounds','nature-sounds','sound','Simple calming background audio','2026-12-16 14:58:48');
/*!40000 ALTER TABLE `categories` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `journal_entries`
--

DROP TABLE IF EXISTS `journal_entries`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `journal_entries` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `mood` enum('great','good','okay','low','stressed') NOT NULL,
  `entry_text` text NOT NULL,
  `entry_date` date NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_journal_user_date` (`user_id`,`entry_date`),
  CONSTRAINT `fk_journal_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `journal_entries`
--

LOCK TABLES `journal_entries` WRITE;
/*!40000 ALTER TABLE `journal_entries` DISABLE KEYS */;
/*!40000 ALTER TABLE `journal_entries` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `sound_tracks`
--

DROP TABLE IF EXISTS `sound_tracks`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `sound_tracks` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `category_id` bigint(20) unsigned DEFAULT NULL,
  `title` varchar(140) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `audio_url` varchar(500) NOT NULL,
  `duration_seconds` int(10) unsigned DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_sounds_category` (`category_id`),
  CONSTRAINT `fk_sounds_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `sound_tracks`
--

LOCK TABLES `sound_tracks` WRITE;
/*!40000 ALTER TABLE `sound_tracks` DISABLE KEYS */;
INSERT INTO `sound_tracks` VALUES (2,3,'Gentle rain','Gentle steady rain, soft even drops, with no voices or music.','sounds/gentle-rain',10,1,'2026-12-16 19:24:22'),(3,3,'Slow ocean waves','Slow calm ocean waves rolling onto a sandy beach.','sounds/slow-ocean-waves',10,1,'2026-12-16 19:24:22'),(4,3,'Brown noise','Smooth deep brown noise with a warm low rumble.','sounds/brown-noise',10,1,'2026-12-16 19:24:22'),(5,3,'Pink noise','Soft pink noise with a balanced, non-harsh sound.','sounds/pink-noise',10,1,'2026-12-16 19:24:22'),(6,3,'Fan hum','A steady electric fan hum in a quiet bedroom.','sounds/fan-hum',10,1,'2026-12-16 19:24:22'),(7,3,'Flowing stream','A small stream flowing gently over pebbles.','sounds/flowing-stream',10,1,'2026-12-16 19:24:22'),(8,3,'Night crickets','Quiet night ambience with soft, evenly spaced crickets.','sounds/night-crickets',10,1,'2026-12-16 19:24:22'),(9,3,'Crackling fireplace','A warm fireplace with soft, gentle crackling and no voices.','sounds/crackling-fireplace',10,1,'2026-12-16 19:24:22');
/*!40000 ALTER TABLE `sound_tracks` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `users` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(120) NOT NULL,
  `email` varchar(190) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_email` (`email`)
) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-17  3:25:33
