

USE master;
GO

CREATE DATABASE PairUpDB;
GO

USE PairUpDB;
GO


CREATE TABLE Users
(
    Id INT IDENTITY(1,1) NOT NULL,
    Login NVARCHAR(50) NOT NULL,
    PasswordHash VARBINARY(64) NOT NULL,
    PasswordSalt VARBINARY(32) NOT NULL,
    PasswordIterations INT NOT NULL,

    CONSTRAINT PK_Users PRIMARY KEY (Id),
    CONSTRAINT UQ_Users_Login UNIQUE (Login),
    CONSTRAINT CK_Users_PasswordIterations
        CHECK (PasswordIterations > 0)
);
GO



CREATE TABLE Profiles
(
    UserId INT NOT NULL,
    Name NVARCHAR(100) NOT NULL,
    GroupName NVARCHAR(50) NOT NULL,
    TimeZoneId NVARCHAR(100) NOT NULL,

    CONSTRAINT PK_Profiles PRIMARY KEY (UserId),

    CONSTRAINT FK_Profiles_Users
        FOREIGN KEY (UserId)
        REFERENCES Users(Id)
);
GO



CREATE TABLE Subjects
(
    Id INT IDENTITY(1,1) NOT NULL,
    Name NVARCHAR(100) NOT NULL,

    CONSTRAINT PK_Subjects PRIMARY KEY (Id),
    CONSTRAINT UQ_Subjects_Name UNIQUE (Name)
);
GO



CREATE TABLE UserSubjects
(
    UserId INT NOT NULL,
    SubjectId INT NOT NULL,

    CONSTRAINT PK_UserSubjects
        PRIMARY KEY (UserId, SubjectId),

    CONSTRAINT FK_UserSubjects_Users
        FOREIGN KEY (UserId)
        REFERENCES Users(Id),

    CONSTRAINT FK_UserSubjects_Subjects
        FOREIGN KEY (SubjectId)
        REFERENCES Subjects(Id)
);
GO



CREATE TABLE Goals
(
    Id INT IDENTITY(1,1) NOT NULL,
    Name NVARCHAR(100) NOT NULL,

    CONSTRAINT PK_Goals PRIMARY KEY (Id),
    CONSTRAINT UQ_Goals_Name UNIQUE (Name)
);
GO


CREATE TABLE UserGoals
(
    UserId INT NOT NULL,
    GoalId INT NOT NULL,

    CONSTRAINT PK_UserGoals
        PRIMARY KEY (UserId, GoalId),

    CONSTRAINT FK_UserGoals_Users
        FOREIGN KEY (UserId)
        REFERENCES Users(Id),

    CONSTRAINT FK_UserGoals_Goals
        FOREIGN KEY (GoalId)
        REFERENCES Goals(Id)
);
GO


CREATE TABLE Availability
(
    Id INT IDENTITY(1,1) NOT NULL,
    UserId INT NOT NULL,
    DayOfWeek TINYINT NOT NULL,
    StartTime TIME NOT NULL,
    EndTime TIME NOT NULL,

    CONSTRAINT PK_Availability PRIMARY KEY (Id),

    CONSTRAINT FK_Availability_Users
        FOREIGN KEY (UserId)
        REFERENCES Users(Id),

    CONSTRAINT CK_Availability_Day
        CHECK (DayOfWeek BETWEEN 0 AND 6),

    CONSTRAINT CK_Availability_Time
        CHECK (StartTime < EndTime)
);
GO


CREATE TABLE MatchRequests
(
    Id INT IDENTITY(1,1) NOT NULL,
    SenderId INT NOT NULL,
    ReceiverId INT NOT NULL,
    Status NVARCHAR(20) NOT NULL
        CONSTRAINT DF_MatchRequests_Status
        DEFAULT N'Pending',

    CreatedAtUtc DATETIME2 NOT NULL
        CONSTRAINT DF_MatchRequests_Created
        DEFAULT SYSUTCDATETIME(),

    UpdatedAtUtc DATETIME2 NOT NULL
        CONSTRAINT DF_MatchRequests_Updated
        DEFAULT SYSUTCDATETIME(),

    PairUser1Id AS
        (CASE WHEN SenderId < ReceiverId
              THEN SenderId ELSE ReceiverId END) PERSISTED,

    PairUser2Id AS
        (CASE WHEN SenderId < ReceiverId
              THEN ReceiverId ELSE SenderId END) PERSISTED,

    CONSTRAINT PK_MatchRequests PRIMARY KEY (Id),

    CONSTRAINT FK_MatchRequests_Sender
        FOREIGN KEY (SenderId)
        REFERENCES Users(Id),

    CONSTRAINT FK_MatchRequests_Receiver
        FOREIGN KEY (ReceiverId)
        REFERENCES Users(Id),

    CONSTRAINT CK_MatchRequests_DifferentUsers
        CHECK (SenderId <> ReceiverId),

    CONSTRAINT CK_MatchRequests_Status
        CHECK (Status IN
        (N'Pending', N'Accepted', N'Rejected', N'Cancelled'))
);
GO

/* Запрет повторных активных запросов одной пары */

CREATE UNIQUE INDEX UX_MatchRequests_ActivePair
ON MatchRequests(PairUser1Id, PairUser2Id)
WHERE Status IN (N'Pending', N'Accepted');
GO


CREATE TABLE Messages
(
    Id INT IDENTITY(1,1) NOT NULL,
    MatchRequestId INT NOT NULL,
    SenderId INT NOT NULL,
    Content NVARCHAR(4000) NOT NULL,

    SentAtUtc DATETIME2 NOT NULL
        CONSTRAINT DF_Messages_SentAt
        DEFAULT SYSUTCDATETIME(),

    OperationId UNIQUEIDENTIFIER NOT NULL,

    CONSTRAINT PK_Messages PRIMARY KEY (Id),

    CONSTRAINT FK_Messages_MatchRequests
        FOREIGN KEY (MatchRequestId)
        REFERENCES MatchRequests(Id),

    CONSTRAINT FK_Messages_Sender
        FOREIGN KEY (SenderId)
        REFERENCES Users(Id),

    CONSTRAINT UQ_Messages_Sender_Operation
        UNIQUE (SenderId, OperationId),

    CONSTRAINT CK_Messages_Content
        CHECK (LEN(Content) > 0)
);
GO


CREATE INDEX IX_Availability_UserId
ON Availability(UserId);

CREATE INDEX IX_UserSubjects_SubjectId
ON UserSubjects(SubjectId);

CREATE INDEX IX_UserGoals_GoalId
ON UserGoals(GoalId);

CREATE INDEX IX_MatchRequests_Receiver_Status
ON MatchRequests(ReceiverId, Status);

CREATE INDEX IX_Messages_MatchRequest_SentAt
ON Messages(MatchRequestId, SentAtUtc);
GO


SELECT
    TABLE_NAME AS TableName
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
GO
