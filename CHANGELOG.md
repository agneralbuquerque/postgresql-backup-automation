# Changelog

All notable changes to PostgreSQL Backup Automation will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2025-01-20

### Added
- Complete script refactoring with improved structure
- Comprehensive README with SEO optimization
- Support for PostgreSQL 11 and 13+
- Detailed troubleshooting section
- Security best practices documentation
- Configuration examples
- Monitoring integration guide

### Changed
- Reorganized all configuration variables to the top of the script
- Improved error handling and logging
- Enhanced email notification format
- Better Zabbix integration

### Fixed
- File permission checks
- Log directory creation
- Network path handling
- pg_dump encoding issues

## [1.0.0] - 2024-XX-XX

### Added
- Initial release
- Full database backup functionality with pg_dump
- Compression with gzip
- Email notifications
- Zabbix monitoring support
- Automatic cleanup (7/30 days retention)
- Comprehensive logging
- Network storage support
