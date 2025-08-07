CREATE DATABASE document_version_db;
USE document_version_db;

CREATE TABLE documents (
    doc_id INT PRIMARY KEY,
    doc_name VARCHAR(100)
);

CREATE TABLE document_versions (
    version_id INT PRIMARY KEY,
    doc_id INT,
    version_number INT,
    version_label VARCHAR(10),
    content TEXT,
    created_at DATE,
    FOREIGN KEY (doc_id) REFERENCES documents(doc_id)
);

CREATE TABLE doc_dependencies (
    doc_id INT,
    depends_on_doc_id INT
);

INSERT INTO documents VALUES
(1, 'Requirements'),
(2, 'Design'),
(3, 'Implementation'),
(4, 'Testing');

INSERT INTO document_versions VALUES
(101, 1, 1, 'v1', 'Initial requirements', '2024-01-01'),
(102, 1, 2, 'v2', 'Updated requirements', '2024-03-01'),
(103, 2, 1, 'v1', 'Initial design', '2024-02-01'),
(104, 2, 2, 'v2', 'Revised design', '2024-04-01'),
(105, 3, 1, 'v1', 'Initial implementation', '2024-05-01'),
(106, 4, 1, 'v1', 'Initial test cases', '2024-06-01');

INSERT INTO doc_dependencies VALUES
(2, 1),
(3, 2),
(4, 3);

WITH version_history AS (
    SELECT 
        doc_id,
        version_id,
        version_number,
        version_label,
        created_at,
        ROW_NUMBER() OVER (PARTITION BY doc_id ORDER BY version_number) AS version_row,
        LAG(content) OVER (PARTITION BY doc_id ORDER BY version_number) AS previous_content
    FROM document_versions
),
latest_versions AS (
    SELECT *
    FROM (
        SELECT *,
               RANK() OVER (PARTITION BY doc_id ORDER BY version_number DESC) AS rnk
        FROM document_versions
    ) AS ranked
    WHERE rnk = 1
),
outdated_versions AS (
    SELECT *
    FROM document_versions
    WHERE version_id NOT IN (SELECT version_id FROM latest_versions)
),
dependency_chain AS (
    SELECT doc_id, depends_on_doc_id, 1 AS level
    FROM doc_dependencies
    UNION ALL
    SELECT d.doc_id, dd.depends_on_doc_id, level + 1
    FROM doc_dependencies dd
    JOIN dependency_chain d ON dd.doc_id = d.depends_on_doc_id
),
broken_versions AS (
    SELECT dv.*
    FROM document_versions dv
    LEFT JOIN documents d ON dv.doc_id = d.doc_id
    WHERE d.doc_id IS NULL
)

SELECT * FROM version_history;
SELECT * FROM latest_versions;
SELECT * FROM outdated_versions;
SELECT * FROM dependency_chain;
SELECT * FROM broken_versions;
